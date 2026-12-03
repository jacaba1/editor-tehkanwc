#!/usr/bin/env python3
"""Genera el editor de una sola página (index.html en la raíz del repositorio).

Une page.html + core.js + presets.js y mete dentro los datos (código Z80 ya
ensamblado, logos y copas, gráficos de la pantalla de victoria).
Uso:  python3 src/build.py
"""
import os
S = os.path.dirname(os.path.abspath(__file__))
R = os.path.dirname(S)
rd = lambda n: open(os.path.join(S, n), encoding='utf-8').read()
core = rd('core.js')
for key, fn in [('%PHOTO_TILES%', None), ('%CODE%', 'code_template3.hex'), ('%WCODE%', 'code_weather.hex'),
                ('%CCODE%', 'code_coop.hex'), ('%BRANDS%', 'brands.json'), ('%VCHARS%', 'vic_chars.json'),
                ('%VSHIRT%', 'vic_shirt.json')]:
    val = ' '.join(rd('photo_tiles.txt').split()) if fn is None else rd(fn).strip()
    core = core.replace(key, val)
os.makedirs(os.path.join(R, 'build'), exist_ok=True)
open(os.path.join(R, 'build', 'core.filled.js'), 'w', encoding='utf-8').write(core)
page = rd('page.html').replace('/*CORE*/', core).replace('/*PRESETS*/', rd('presets.js'))
page = page.replace('%GRASS%', __import__('base64').b64encode(open(os.path.join(S, 'grass.png'), 'rb').read()).decode())
page = page.replace('%HEADLOGO%', __import__('base64').b64encode(open(os.path.join(S, 'header_logo.webp'), 'rb').read()).decode())
for b in ('og', 'cl', 'pl', 'll'):
    page = page.replace('%BRANDEX_' + b + '%', __import__('base64').b64encode(open(os.path.join(S, 'brand_' + b + '.webp'), 'rb').read()).decode())
open(os.path.join(R, 'index.html'), 'w', encoding='utf-8').write(page)
print('index.html', len(page), 'bytes')
