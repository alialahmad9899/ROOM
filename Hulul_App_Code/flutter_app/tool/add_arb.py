"""Append keys to the three ARB files: python tool/add_arb.py keys.json
keys.json = {"key": {"ar": "...", "de": "...", "en": "...", "@": {...optional placeholders}}}
Existing keys are replaced in place order-wise at the end."""
import json
import sys
from collections import OrderedDict

src = json.load(open(sys.argv[1], encoding='utf-8'), object_pairs_hook=OrderedDict)
for lang in ('ar', 'de', 'en'):
    p = f'lib/l10n/app_{lang}.arb'
    d = json.load(open(p, encoding='utf-8'), object_pairs_hook=OrderedDict)
    for k, v in src.items():
        d[k] = v[lang]
        if lang == 'ar' and '@' in v:
            d['@' + k] = v['@']
    open(p, 'w', encoding='utf-8', newline='\n').write(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
print('ok', len(src))
