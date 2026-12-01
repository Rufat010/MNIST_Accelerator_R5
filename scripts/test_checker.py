#!/usr/bin/env python3
"""Prove the R5 checker rejects corrupt expectations and an expired deadline.
Runs each case in an isolated temporary project; never changes real goldens.
"""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from generate_golden import ROOT

cases=[('hidden.txt','R5 hidden mismatch'),('logits.txt','R5 logit mismatch'),
       ('predictions.txt','R5 prediction mismatch'),(None,'Inference timeout')]
lines=[]
for filename,reason in cases:
    with tempfile.TemporaryDirectory(prefix='mnist-r5-negative-') as d:
        root=Path(d)/'project'
        shutil.copytree(ROOT,root,ignore=shutil.ignore_patterns('.r5_*','__pycache__','evidence','report*'))
        if filename:
            path=root/'sim_1/golden'/filename
            values=path.read_text().splitlines()
            values[0]=str(int(values[0])+1)
            path.write_text('\n'.join(values)+'\n')
        args=[sys.executable,str(root/'scripts/run_sim.py'),'--images','16','--skip-generate']
        if filename is None:
            args += ['--core-timeout','10']
        result=subprocess.run(args,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        if result.returncode==0 or reason not in result.stdout:
            print(result.stdout)
            raise SystemExit('Negative test did not fail for the expected reason: '+reason)
        line='PASS rejected '+(filename or 'short deadline')+': '+reason
        lines.append(line)
        print(line)
(ROOT/'evidence/checker_negative_tests.txt').write_text('\n'.join(lines)+'\n')
