#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""CI smoke test using real Redis, Node and Nginx containers."""
import json, os, re, time, urllib.request, urllib.parse, urllib.error
base = 'http://127.0.0.1:' + os.getenv('HTTP_PORT', '18080')
def call(path, data=None, content_type=None, expected=200):
    headers = {'Content-Type': content_type} if content_type else {}
    req = urllib.request.Request(base + path, data=data, headers=headers)
    try:
        r = urllib.request.urlopen(req, timeout=30)
    except urllib.error.HTTPError as e:
        r = e
    with r:
        assert r.status == expected, (path, r.status, expected)
        return r.read().decode('utf-8'), r.headers
for path in ['/healthz', '/readyz']:
    body, _ = call(path)
    assert json.loads(body)['status'] in ['ok', 'ready']
for lang in ['en', 'ru']:
    page, _ = call('/?lang=' + lang)
    assert f'lang="{lang}"' in page
body, h = call('/api/v1/convert', json.dumps({'markdown': '# Example\n\n**Body**'}).encode(), 'application/json')
assert 'Body' in json.loads(body)['cleanText'] and h['Cache-Control'] == 'no-store'
body, h = call('/convert?lang=en', urllib.parse.urlencode({'markdown': '# Example\n\n**Body**'}).encode(), 'application/x-www-form-urlencoded')
m = re.search(r'/download/([0-9a-f-]{36})', body)
assert m, 'result identifier missing'
ident = m.group(1)
text, h = call('/download/' + ident)
assert 'Body' in text and h['Cache-Control'] == 'no-store'
text2, _ = call('/result/' + ident + '/full')
assert json.loads(text2)['cleanText'] == text
if int(os.getenv('RESULT_TTL_SECONDS', '5')) <= 10:
    time.sleep(int(os.getenv('RESULT_TTL_SECONDS', '5')) + 1)
    call('/result/' + ident + '/full', expected=404)
print('Compose smoke: liveness, readiness, EN/RU, API, web result, download, Redis expiry PASS')
