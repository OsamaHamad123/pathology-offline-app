"""What the gate's "mostly dark" rule blocks on the Kather-2016 tissue tiles:
confident answers, and how many are wrong, with and without the rule.
Source of the decision table in results/external_pack_eval.md. Prints only.

    .venv/Scripts/python -B tools/dark_rule_effect.py

Needs the sibling repository stain-shift-pathology and its data (read only).
"""
import json
import sys
from pathlib import Path

sys.dont_write_bytecode=True
import numpy as np
R = str(Path(__file__).resolve().parents[2]) + '/'
sys.path[:0]=[R+'pathology-offline-app/tools',R+'stain-shift-pathology/src']
import calibrate_ood_gate as G
from external_eval import ACCEPT,K16,K16_CLASSES
meta=json.load(open(R+'pathology-offline-app/assets/model/model_meta.json')); gate=json.load(open(R+'pathology-offline-app/results/ood_gate_eval.json'))
th=dict(gate['thresholds'],band=0); band=[(th['hue_lo'],th['hue_hi'])]
mu=np.array(gate['logit_gaussian']['means']); prec=np.array(gate['logit_gaussian']['precision'])
T,thr=meta['abstain']['temperature'],meta['abstain']['threshold']
d=np.load(K16); kx,ky=d['images'],d['labels']
nodark=dict(th,max_dark_fraction=1.01)
tot={}
for i,n in enumerate(K16_CLASSES):
    if n in('COMPLEX','EMPTY'): continue
    x=kx[ky==i]; z=G.onnx_logits('int8',x); S=G.tile_stats(x,band)
    e=z[:,None,:]-mu[None]; score=np.einsum('nki,ij,nkj->nk',e,prec,e).min(1); pred=z.argmax(1)
    p=np.exp(z/T-G.logsumexp(z/T)[:,None]).max(1); ok=np.isin(pred,list(ACCEPT[n])); conf=p>=thr
    for tag,t in (('with',th),('without',nodark)):
        lev,_=G.decide(S,score,pred,t)
        for how,m in (('incl_warned',(lev<2)&conf),('shown',(lev==0)&conf)):
            a,w=int(m.sum()),int((m&~ok).sum()); k=(tag,how); A,W=tot.get(k,(0,0)); tot[k]=(A+a,W+w); print(n,len(x),tag,how,a,w)
for how in('incl_warned','shown'):
    a,b=tot['with',how],tot['without',how]; print(how,a,b,'extra',b[0]-a[0],'wrong',b[1]-a[1],round(100*(b[1]-a[1])/(b[0]-a[0]),1), 'err%',round(100*a[1]/a[0],1),round(100*b[1]/b[0],1))
