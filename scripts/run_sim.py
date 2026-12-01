#!/usr/bin/env python3
"""Reproducible VHDL-2008 simulation. Python 3 + NVC, GHDL or Vivado tools."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
from generate_golden import generate, ROOT

SOURCES = ['rom.vhd','rom_sp.vhd','ram.vhd','db_fsm.vhd','rising_edge_detector.vhd',
           'processing_elements.vhd','relu.vhd','arg_max.vhd','inference_handler.vhd','top.vhd']

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--simulator',choices=['nvc','ghdl','xsim'],default='nvc')
    p.add_argument('--images',type=int,default=256)
    p.add_argument('--debounce-bits',type=int,default=4)
    p.add_argument('--core-timeout',type=int,default=30000)
    p.add_argument('--skip-generate',action='store_true',help='Use existing golden values (also for checker tests)')
    p.add_argument('--log',default=None)
    a=p.parse_args()
    if not 16<=a.images<=256 or not 1<=a.debounce_bits<=20 or a.core_timeout<1:
        p.error('images must be 16..256, debounce bits 1..20, timeout positive')
    if not a.skip_generate:
        generate()
    build=ROOT/'sources_1'/f'.r5_{a.simulator}'
    build.mkdir(exist_ok=True)
    log=ROOT/'evidence'/(a.log or f'{a.simulator}_{a.images}_db{a.debounce_bits}.log')
    log.parent.mkdir(parents=True,exist_ok=True)
    src=[ROOT/'sim_1/new/r5_probe_pkg.vhd']+[ROOT/'sources_1/new'/s for s in SOURCES]+[ROOT/'sim_1/new/top_tb.vhd']
    generics=[f'NUM_IMAGES={a.images}',f'DEBOUNCE_BITS={a.debounce_bits}',f'CORE_TIMEOUT={a.core_timeout}']
    if a.simulator=='nvc':
        commands=[['nvc','--std=2008','-a',*map(str,src)],
            ['nvc','--std=2008','-e',*['-g'+g for g in generics],'top_tb'],
            ['nvc','--std=2008','-r','top_tb','--exit-severity=error']]
    elif a.simulator=='ghdl':
        commands=[['ghdl','-a','--std=08',*map(str,src)],['ghdl','-e','--std=08','top_tb'],
            ['ghdl','-r','--std=08','top_tb',*['-g'+g for g in generics],'--assert-level=error']]
    else:
        batch=build/'run.tcl'
        batch.write_text('run all\nquit\n')
        options=build/'xelab.f'
        options.write_text('\n'.join('-generic_top "'+g+'"' for g in generics)+'\n')
        commands=[['xvhdl','--2008',*map(str,src)],
            ['xelab','top_tb','-s','r5_snapshot','-f',str(options)],
            ['xsim','r5_snapshot','-tclbatch',str(batch)]]
    with log.open('w') as out:
        for command in commands:
            # Windows Vivado launchers are .bat; resolve them without shell quoting.
            executable=shutil.which(command[0])
            if not executable:
                raise SystemExit(f'{command[0]} not on PATH. Open its command prompt or install it.')
            command[0]=executable
            out.write('COMMAND '+repr(command)+'\n'); out.flush()
            result=subprocess.run(command,cwd=build,stdout=out,stderr=subprocess.STDOUT)
            out.flush()
            if result.returncode:
                print(log.read_text()[-5000:])
                raise SystemExit(result.returncode)
    text=log.read_text()
    expected=f'R5 PASS images={a.images} hidden_checks={a.images*64} logit_checks={a.images*10} prediction_checks={a.images}'
    if expected not in text:
        print(text[-5000:])
        raise SystemExit('No R5 completion marker: simulation did not pass')
    print(text[text.rfind('R5 PASS'):].splitlines()[0])
    print(f'Log: {log}')

if __name__=='__main__':
    main()
