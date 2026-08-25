import urllib.request, json, ssl

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

base = 'https://customer.caldimservices.online'

req = urllib.request.Request(
    base + '/api/catalog/services/?category=ac_appliance',
    headers={'Accept': 'application/json'}
)
with urllib.request.urlopen(req, context=ctx, timeout=15) as r:
    data = json.loads(r.read())

services = data.get('data', [])
print('SERVICE FIELD NAMES (first item):')
if services:
    for k, v in services[0].items():
        print('  ' + str(k) + ': ' + str(repr(v))[:80])
print()

req2 = urllib.request.Request(base + '/api/catalog/categories/', headers={'Accept': 'application/json'})
with urllib.request.urlopen(req2, context=ctx, timeout=15) as r2:
    cats = json.loads(r2.read())

cats_list = cats.get('data', [])
for c in cats_list[:3]:
    subs = c.get('subcategories', 'NO_SUBCATEGORIES_KEY')
    name = c.get('name', '?')
    img = c.get('image', 'NO_IMAGE')
    print('Category: ' + str(name) + ' | image: ' + str(img) + ' | subcats: ' + str(subs)[:60])
