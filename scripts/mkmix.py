# Writes tensor-type files for each candidate mix. First match wins in llama-quantize.
import os
DENSE = {
 'hi':   dict(qkvg='q6_K', qsa='q8_0', ssm_out='q8_0', hc='q8_0', shexp='q8_0', out='q6_K', emb='q6_K'),
 'lean': dict(qkvg='q5_K', qsa='q6_K', ssm_out='q6_K', hc='q6_K', shexp='q6_K', out='q5_K', emb='q5_K'),
}
# name: (gate, up, down, dense, ple)
MIX = {
 'IQ2_XXS': ('iq2_xxs','iq2_xxs','iq2_xs', 'lean','iq4_nl'),
 'IQ2_M':   ('iq2_s',  'iq2_s',  'iq3_xxs','lean','iq4_nl'),
 'IQ3_XXS': ('iq3_xxs','iq3_xxs','iq3_s', 'lean','iq4_nl'),
 'IQ3_M':   ('iq3_s',  'iq3_s',  'iq4_xs','hi',  'iq4_nl'),
 'IQ4_XS':  ('iq4_xs', 'iq4_xs', 'iq4_xs','hi',  'iq4_nl'),
 'Q4_K_M':  ('q4_K',   'q4_K',   'q5_K',  'hi',  'iq4_nl'),
 'Q5_K_M':  ('q5_K',   'q5_K',   'q6_K',  'hi',  'q5_0'),
}
for name,(g,u,d,dn,ple) in MIX.items():
    D = DENSE[dn]
    lines = [
     f'per_layer_token_embd\\.weight={ple}', f'^token_embd\\.weight={D["emb"]}', f'^output\\.weight={D["out"]}',
     f'ffn_gate_exps={g}', f'ffn_up_exps={u}', f'ffn_down_exps={d}',
     f'attn_qkv_gate={D["qkvg"]}', f'attn_(q|k|v|output)\\.weight={D["qsa"]}', f'ssm_out={D["ssm_out"]}',
     f'ssm_beta_alpha=q8_0', f'hc_(attn|ffn)_(up|down_inject)={D["hc"]}', f'(output_hc_|nextn\\.hc_head_)(up|down)=q8_0',
     f'ffn_(gate|up|down)_shexp={D["shexp"]}', f'nextn\\.eh_proj=q8_0', f'ple_(key|value)=q8_0',
     f'indexer\\.(q|k)_proj=q8_0',
    ]
    open(f'mixes/{name}.txt','w').write('\n'.join(lines)+'\n')
print(' '.join(MIX))
