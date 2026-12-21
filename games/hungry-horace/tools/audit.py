#!/usr/bin/env python3
"""Scenario audit: paired original-vs-port runs, print-only.

Each scenario runs the original and the port headlessly at the
same main-loop count and prints both state reports for manual
comparison.  This script makes no assertions and has no
pass/fail exit status -- a clean run does not by itself prove
equivalence.  The asserting audit is
tools/audit_visual_behavior.py (48 scenarios, with the
exemptions documented there).  Screenshots are written to
analysis/audit-*.ppm for inspection.
"""
import os, subprocess, sys
ROM=os.environ.get('ROM','48.rom')
def run(name,patched=True,loops=200,keys='',poke_pc='',poke_loop='',frames=3000):
    env=os.environ.copy();env['STOP_LOOPS']=str(loops)
    if poke_pc:env['POKE_PC']=poke_pc
    if poke_loop:env['POKE_LOOP']=poke_loop
    code='build/original-patched.bin' if patched else 'analysis/code.bin'
    if patched:
        env['RENDERER']='build/iso_renderer.bin';env['SYMS']='build/iso_renderer.sym'
    out=subprocess.run(['./analysis/orig_harness',ROM,'analysis/screen.scr',code,str(frames),f'analysis/audit-{name}.ppm',keys],
                       env=env,text=True,capture_output=True,timeout=120)
    print(f'\n== {name} {"ISO" if patched else "ORIG"} ==')
    print(out.stdout.strip())
    if out.stderr:print('STDERR',out.stderr.strip())
    return out.stdout

def pos(x,y):return ((y&0x18)<<8)|(((y&7)<<5)|x)
if __name__=='__main__':
    # Bell: Horace adjacent left of park-1 bell (10,19), in play mode via key at title.
    bell=f'6229:7c6b={pos(9,19):04x}w;6229:7c6d={pos(9,19):04x}w;6229:7c70=01'
    run('bell-orig',False,30,'10-80:T',bell)
    run('bell-iso',True,30,'10-80:T',bell)
    # Multiple guards: release all at first loop.
    guards='6229:6da6=0000w;6229:6da8=0000w;6229:6daa=0000w;6229:6dac=0000w;6229:6b0a=04'
    for rec,(gx,gy) in zip((0x6de3,0x6e0e,0x6e39,0x6e64),((21,12),(20,12),(22,12),(21,11))):
        guards+=f';6229:{rec:04x}={pos(gx,gy):04x}w;6229:{rec+4:04x}={pos(gx,gy):04x}w;6229:{rec+6:04x}=00'
    run('guards-orig',False,80,'10-80:T',guards)
    run('guards-iso',True,80,'10-80:T',guards)
    # Park loopback: at park-advance entry pretend park 4, speed 8.
    run('loopback-orig',False,20,'10-80:T','60e9:7c63=03;60e9:7c62=08')
    run('loopback-iso',True,20,'10-80:T','60e9:7c63=03;60e9:7c62=08')
    # Exit park 1 to park 2.
    exitp=f'6229:7c6b={pos(29,19):04x}w;6229:7c6d={pos(29,19):04x}w;6229:7c70=01;6229:7c61=01'
    run('exit-orig',False,40,'10-80:T',exitp)
    run('exit-iso',True,40,'10-80:T',exitp)
    # Gate teleport park 1: Horace left of gate (16,14), moving right.
    gate=f'6229:7c6b={pos(14,14):04x}w;6229:7c6d={pos(14,14):04x}w;6229:7c70=01;6229:7c61=01'
    run('gate-orig',False,40,'10-80:T',gate)
    run('gate-iso',True,40,'10-80:T',gate)
    # Flower: Horace footprint covers one flower at (2,4).
    flower=f'6229:7c6b={pos(1,4):04x}w;6229:7c6d={pos(1,4):04x}w'
    run('flower-orig',False,20,'10-80:T',flower)
    run('flower-iso',True,20,'10-80:T',flower)
    # Lunch/fruit: force lunch timer expiry; guard movement should reveal it.
    run('lunch-orig',False,160,'10-80:T','6229:7c65=0001w')
    run('lunch-iso',True,160,'10-80:T','6229:7c65=0001w')
    # Panic guard capture and Horace caught: guard overlaps Horace.
    overlap=f'6229:6de3={pos(1,13):04x}w;6229:6de7={pos(1,13):04x}w;6229:7c6b={pos(1,13):04x}w;6229:7c6d={pos(1,13):04x}w'
    run('panic-capture-orig',False,30,'10-80:T',overlap+';6229:6dae=03e8w;6229:7c73=0000w')
    run('panic-capture-iso',True,30,'10-80:T',overlap+';6229:6dae=03e8w;6229:7c73=0000w')
    run('caught-orig',False,30,'10-80:T',overlap+';6229:6dae=0000w;6229:7c78=03')
    run('caught-iso',True,30,'10-80:T',overlap+';6229:6dae=0000w;6229:7c78=03')
    run('gameover-orig',False,30,'10-80:T',overlap+';6229:6dae=0000w;6229:7c78=01')
    run('gameover-iso',True,30,'10-80:T',overlap+';6229:6dae=0000w;6229:7c78=01')
    # Extra life threshold via flower at 9990.
    run('extralife-orig',False,20,'10-80:T',flower+';6229:7c73=2706w;6229:7c78=03;6229:7c77=02')
    run('extralife-iso',True,20,'10-80:T',flower+';6229:7c73=2706w;6229:7c78=03;6229:7c77=02')

