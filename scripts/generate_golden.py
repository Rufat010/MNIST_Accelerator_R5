#!/usr/bin/env python3
"""Independent scalar integer reference; no HDL results are used.

Equations and ordering confirmed against the assignment and course golden():
W1 and W2 are neuron-major; pixel 0 is the RIGHTMOST image-file bit;
h=max(0,b1+W1*x), logits=b2+W2*h; argmax selects first maximum.
No scale, shift, rounding, or saturation is applied.
"""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def signed_mem(path, width, count):
    words = path.read_text().split()
    if len(words) != count:
        raise ValueError(f'{path}: expected {count} words, got {len(words)}')
    values = [int(word, 16) for word in words]
    if any(v < 0 or v >= 1 << width for v in values):
        raise ValueError(f'{path}: value outside {width} bits')
    return [v - (1 << width) if v & (1 << (width - 1)) else v for v in values]

def generate(root=ROOT):
    data = root / 'sources_1/imports'
    paths = {name: data / 'fpga_export' / f'{name}.mem' for name in ('w1','b1','w2','b2')}
    paths.update(images=data/'sim_data/images_784.mem', labels=data/'sim_data/labels.mem')
    w1 = signed_mem(paths['w1'], 8, 64*784)
    b1 = signed_mem(paths['b1'], 32, 64)
    w2 = signed_mem(paths['w2'], 8, 10*64)
    b2 = signed_mem(paths['b2'], 32, 10)
    images = paths['images'].read_text().split()
    labels = list(map(int, paths['labels'].read_text().split()))
    if len(images) != 256 or len(labels) != 256:
        raise ValueError('Expected 256 images and labels')
    if any(len(s)!=784 or set(s)-{'0','1'} for s in images):
        raise ValueError('Each image must contain exactly 784 binary digits')
    if any(x < 0 or x > 9 for x in labels):
        raise ValueError('Labels must be digits 0 through 9')
    records = []
    for index, image in enumerate(images):
        x = [int(c) for c in reversed(image)]
        pre = [b1[j] + sum(w1[j*784+k]*x[k] for k in range(784)) for j in range(64)]
        h = [max(0, v) for v in pre]
        z = [b2[j] + sum(w2[j*64+k]*h[k] for k in range(64)) for j in range(10)]
        if any(v > 65535 for v in h):
            raise ValueError(f'Image {index}: hidden value exceeds 16-bit storage')
        if any(not -(1<<31) <= v < (1<<31) for v in pre+z):
            raise ValueError(f'Image {index}: sum exceeds signed 32-bit storage')
        prediction = max(range(10), key=lambda j:z[j])
        records.append(dict(image=index, label=labels[index], prediction=prediction, hidden=h, logits=z))
    out = root/'sim_1/golden'
    out.mkdir(parents=True, exist_ok=True)
    for filename, values in (
        ('hidden.txt', [v for r in records for v in r['hidden']]),
        ('logits.txt', [v for r in records for v in r['logits']]),
        ('predictions.txt', [r['prediction'] for r in records])):
        (out/filename).write_text(''.join(f'{v}\n' for v in values))
    summary = dict(model='Independent scalar integer reference following the course equations; see evidence/course_reference_check.json for official-function cross-check',
        equations=['h[j] = max(0, b1[j] + sum(W1[j,k]*x[k]))',
                   'z[c] = b2[c] + sum(W2[c,j]*h[j])', 'prediction = first argmax(z)'],
        image_order='pixel 0 is rightmost character', weight_order='neuron-major',
        images=256, label_matches=sum(r['prediction']==r['label'] for r in records),
        hidden_min=min(v for r in records for v in r['hidden']),
        hidden_max=max(v for r in records for v in r['hidden']),
        logits_min=min(v for r in records for v in r['logits']),
        logits_max=max(v for r in records for v in r['logits']),
        sha256={k:hashlib.sha256(p.read_bytes()).hexdigest() for k,p in paths.items()},
        first_image=records[0])
    (out/'reference_summary.json').write_text(json.dumps(summary,indent=2)+'\n')
    print(f"Generated 256 reference cases; {summary['label_matches']}/256 reference label matches")
    return records

if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root',type=Path,default=ROOT)
    generate(parser.parse_args().root.resolve())
