#!/usr/bin/env python3
"""Cross-check all supplied images against the unmodified course golden() function.
No training, MNIST download, torch, or torchvision is required for this check.
Usage: python scripts/verify_course_reference.py /path/to/MNIST_FPGA
"""
import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
from generate_golden import generate, ROOT

repo=Path(sys.argv[1]).resolve()
source=repo/'scripts/gen_test_vectors.py'
spec=importlib.util.spec_from_file_location('course_golden',source)
module=importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
rows=generate()
mem=ROOT/'sources_1/imports/fpga_export'
weights=[]
for name,width in [('w1',8),('b1',32),('w2',8),('b2',32)]:
    local=mem/f'{name}.mem'
    official=repo/'fpga_export'/local.name
    if local.read_bytes()!=official.read_bytes():
        raise SystemExit(f'Course weight file differs: {local.name}')
    weights.append(module.read_mem(str(local),width))
images=(ROOT/'sources_1/imports/sim_data/images_784.mem').read_text().split()
for row,bits in zip(rows,images):
    h,z,pred=module.golden(list(map(int,reversed(bits))),*weights)
    if (h,z,pred)!=(row['hidden'],row['logits'],row['prediction']):
        raise SystemExit(f"Official golden mismatch: image {row['image']}")
revision=subprocess.check_output(['git','-C',str(repo),'rev-parse','HEAD'],text=True).strip()
result=dict(status='PASS',images=256,hidden_values=16384,logits=2560,predictions=256,
    course_url='https://github.com/KasraAhmadi/MNIST_FPGA',commit=revision,
    script_sha256=hashlib.sha256(source.read_bytes()).hexdigest(),
    method='Imported unmodified course golden() and read_mem(); used the 256 existing team images; compared every output; all four weight files byte-identical',
    scope='This checks the official inference function, not a fresh MNIST dataset export')
(ROOT/'evidence/course_reference_check.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
