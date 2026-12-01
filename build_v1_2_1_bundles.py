import glob
import hashlib
import html as html_lib
import json
import os
import re
import time
import zipfile
import requests

SCRATCH_CACHE = r'C:\Users\gouta\.gemini\antigravity\brain\d9a867d5-86b2-4a51-87df-240c34d56b53\scratch\translation_cache.json'
IN_DIR = r'd:\ShikshaEdge\final_split_bundles\curriculum'
SQL_OUT = r'd:\ShikshaEdge\publish_v1_2_1_bundles.sql'

def has_latin(s: str) -> bool:
    return bool(re.search(r'[A-Za-z]{2,}', str(s or '')))

def load_cache() -> dict:
    if os.path.exists(SCRATCH_CACHE):
        with open(SCRATCH_CACHE, 'r', encoding='utf-8') as f:
            data = json.load(f)
        # Drop any failed identity entries so they are retried cleanly
        return {
            'kn': {k: v for k, v in data.get('kn', {}).items() if v != k},
            'hi': {k: v for k, v in data.get('hi', {}).items() if v != k},
        }
    return {'kn': {}, 'hi': {}}

def save_cache(cache: dict):
    os.makedirs(os.path.dirname(SCRATCH_CACHE), exist_ok=True)
    with open(SCRATCH_CACHE, 'w', encoding='utf-8') as f:
        json.dump(cache, f, ensure_ascii=False, indent=2)

def _gtx_translate(text: str, target: str) -> str:
    for attempt in range(4):
        try:
            r = requests.post(
                'https://translate.googleapis.com/translate_a/single',
                data={'client': 'gtx', 'sl': 'en', 'tl': target, 'dt': 't', 'q': text},
                timeout=15,
            )
            if r.status_code == 200:
                data = r.json()
                return ''.join(seg[0] for seg in data[0] if seg and seg[0]).strip()
        except Exception:
            pass
        time.sleep(0.5 * (attempt + 1))
    return text

def translate_batch(texts: list[str], target: str, cache: dict) -> dict[str, str]:
    lang_cache = cache.setdefault(target, {})
    missing = [t for t in texts if t and t not in lang_cache]
    if not missing:
        return lang_cache

    print(f'[{target}] Translating {len(missing)} items in newline batches...', flush=True)
    chunk_size = 20
    for i in range(0, len(missing), chunk_size):
        chunk = missing[i:i + chunk_size]
        cleaned = [c.replace('\r', ' ').replace('\n', ' ').strip() for c in chunk]
        joined = '\n'.join(cleaned)
        done_batch = False
        if len(joined) < 3500:
            time.sleep(0.25)
            res = _gtx_translate(joined, target)
            lines = [ln.strip() for ln in res.splitlines() if ln.strip()]
            if len(lines) == len(chunk):
                for orig, tr in zip(chunk, lines):
                    lang_cache[orig] = tr
                done_batch = True
        if not done_batch:
            for orig in chunk:
                time.sleep(0.15)
                lang_cache[orig] = _gtx_translate(orig, target)
        save_cache(cache)
        print(f'[{target}] {min(i + chunk_size, len(missing))}/{len(missing)}', flush=True)
    return lang_cache

def should_translate_option(subj_id: str, en_text: str, other_translated: bool) -> bool:
    if not has_latin(en_text):
        return False
    is_lang_subj = ('_eng' in subj_id or subj_id.startswith('eng_') or '_hin' in subj_id or subj_id.startswith('hin_'))
    if not is_lang_subj:
        return True
    # For English/Hindi language subjects, translate if it's already translated in the other regional language
    # or if it's a multi-word comprehension/explanation sentence (>= 3 words)
    if other_translated:
        return True
    return len(en_text.split()) >= 3

def strip_tags(s: str) -> str:
    return html_lib.unescape(re.sub(r'<[^>]+>', '', s)).strip()

def update_css(css: str) -> str:
    if '.lang-hi' in css:
        return css
    addition = (
        '\n.lang-hi { display: none; }\n'
        'body.hi .lang-en { display: none; }\n'
        'body.hi .lang-kn { display: none; }\n'
        'body.hi .lang-hi { display: inline; }\n'
        'body.hi div.lang-hi, body.hi p.lang-hi { display: block; }\n'
        'div.lang-hi, p.lang-hi { display: none; }\n'
    )
    return css + addition

def update_js(js: str) -> str:
    if 'btn-lang-hi' in js:
        return js
    old_block = """  function applyState() {
    document.body.classList.toggle('kn', currentLang === 'kn');
    document.body.classList.toggle('dark', isDark);
    const btnEn = document.getElementById('btn-lang-en');
    const btnKn = document.getElementById('btn-lang-kn');
    if (btnEn) btnEn.classList.toggle('active', currentLang !== 'kn');
    if (btnKn) btnKn.classList.toggle('active', currentLang === 'kn');
  }"""
    new_block = """  function applyState() {
    document.body.classList.toggle('kn', currentLang === 'kn');
    document.body.classList.toggle('hi', currentLang === 'hi');
    document.body.classList.toggle('dark', isDark);
    const btnEn = document.getElementById('btn-lang-en');
    const btnKn = document.getElementById('btn-lang-kn');
    const btnHi = document.getElementById('btn-lang-hi');
    if (btnEn) btnEn.classList.toggle('active', currentLang !== 'kn' && currentLang !== 'hi');
    if (btnKn) btnKn.classList.toggle('active', currentLang === 'kn');
    if (btnHi) btnHi.classList.toggle('active', currentLang === 'hi');
  }"""
    if old_block in js:
        return js.replace(old_block, new_block)
    return js

def main():
    cache = load_cache()
    zips = sorted(glob.glob(os.path.join(IN_DIR, 'class_*_curriculum_v1.2.0.zip')))
    assert len(zips) == 5, f'Expected 5 v1.2.0 curriculum zips, found {len(zips)}'

    # Pass 1: collect all unique strings to translate
    need_kn = set()
    need_hi = set()
    for p in zips:
        with zipfile.ZipFile(p) as z:
            c = json.loads(z.read('content.json'))
            for s in c.get('subjects', []):
                sid = s.get('id', '')
                for t in s.get('topics', []):
                    for q in t.get('questions', []):
                        h_en = str(q.get('hint', '')).strip()
                        h_kn = str(q.get('hint_kn', '')).strip()
                        if has_latin(h_en) and (not h_kn or h_kn == h_en):
                            need_kn.add(h_en)
                        for o in q.get('options', []):
                            en = str(o.get('text', '')).strip()
                            kn = str(o.get('text_kn', '')).strip()
                            hi = str(o.get('text_hi', '')).strip()
                            kn_ok = bool(kn) and kn != en
                            hi_ok = bool(hi) and hi != en
                            if not kn_ok and should_translate_option(sid, en, hi_ok):
                                need_kn.add(en)
                            if not hi_ok and should_translate_option(sid, en, kn_ok):
                                need_hi.add(en)
            for n in z.namelist():
                if n.endswith('.html'):
                    txt = z.read(n).decode('utf-8')
                    for _, inner in re.findall(r'<(span|div|p)\s+class=["\']lang-en["\']>(.*?)</\1>', txt, re.S):
                        plain = strip_tags(inner)
                        if has_latin(plain):
                            need_hi.add(plain)

    print(f'Translating {len(need_kn)} unique strings to Kannada and {len(need_hi)} unique strings to Hindi...')
    kn_map = translate_batch(sorted(need_kn), 'kn', cache)
    hi_map = translate_batch(sorted(need_hi), 'hi', cache)

    # Pass 2: build v1.2.1 ZIPs
    sql_lines = [
        '-- ShikshaEdge v1.2.1 Trilingual Curriculum Publication SQL',
        '-- Run after uploading class_03..class_07 v1.2.1 ZIPs to curriculum-bundles storage bucket.',
        '',
    ]
    stats = []
    for p in zips:
        out_p = p.replace('_v1.2.0.zip', '_v1.2.1.zip')
        opts_kn_fixed = 0
        opts_hi_fixed = 0
        hints_kn_fixed = 0
        html_hi_added = 0

        with zipfile.ZipFile(p, 'r') as zin:
            files = {n: zin.read(n) for n in zin.namelist()}

        c = json.loads(files['content.json'].decode('utf-8'))
        for s in c.get('subjects', []):
            sid = s.get('id', '')
            for t in s.get('topics', []):
                for q in t.get('questions', []):
                    h_en = str(q.get('hint', '')).strip()
                    h_kn = str(q.get('hint_kn', '')).strip()
                    if has_latin(h_en) and (not h_kn or h_kn == h_en) and h_en in kn_map:
                        q['hint_kn'] = kn_map[h_en]
                        hints_kn_fixed += 1
                    for o in q.get('options', []):
                        en = str(o.get('text', '')).strip()
                        kn = str(o.get('text_kn', '')).strip()
                        hi = str(o.get('text_hi', '')).strip()
                        kn_ok = bool(kn) and kn != en
                        hi_ok = bool(hi) and hi != en
                        if not kn_ok and should_translate_option(sid, en, hi_ok) and en in kn_map:
                            o['text_kn'] = kn_map[en]
                            opts_kn_fixed += 1
                        if not hi_ok and should_translate_option(sid, en, kn_ok) and en in hi_map:
                            o['text_hi'] = hi_map[en]
                            opts_hi_fixed += 1

        files['content.json'] = json.dumps(c, ensure_ascii=False, indent=2).encode('utf-8')
        files['shared/revision.css'] = update_css(files['shared/revision.css'].decode('utf-8')).encode('utf-8')
        files['shared/revision.js'] = update_js(files['shared/revision.js'].decode('utf-8')).encode('utf-8')

        for n in list(files.keys()):
            if not n.endswith('.html'):
                continue
            txt = files[n].decode('utf-8')
            if 'id="btn-lang-hi"' not in txt:
                txt = txt.replace(
                    '<button id="btn-lang-kn" class="ctrl-btn" onclick="setLang(\'kn\')">ಕನ್ನಡ</button>',
                    '<button id="btn-lang-kn" class="ctrl-btn" onclick="setLang(\'kn\')">ಕನ್ನಡ</button>\n      <button id="btn-lang-hi" class="ctrl-btn" onclick="setLang(\'hi\')">हिन्दी</button>',
                )

            # Insert <tag class="lang-hi">...</tag> after <tag class="lang-kn">...</tag>
            pattern = re.compile(
                r'(<(span|div|p)\s+class=["\']lang-en["\']>(.*?)</\2>\s*<\2\s+class=["\']lang-kn["\']>.*?</\2>)',
                re.S,
            )

            def add_hi(m):
                full_block = m.group(1)
                tag = m.group(2)
                en_inner = m.group(3)
                if f'class="lang-hi"' in full_block or f"class='lang-hi'" in full_block:
                    return full_block
                plain = strip_tags(en_inner)
                hi_text = hi_map.get(plain, plain) if has_latin(plain) else plain
                return f'{full_block}<{tag} class="lang-hi">{html_lib.escape(hi_text)}</{tag}>'

            # Only add if not already present
            if 'class="lang-hi"' not in txt:
                txt = pattern.sub(add_hi, txt)
                html_hi_added += 1

            files[n] = txt.encode('utf-8')

        manifest = json.loads(files['manifest.json'].decode('utf-8'))
        class_id = manifest['class_id']
        class_num = class_id.split('_')[-1].zfill(2)
        manifest['version'] = '1.2.1'
        manifest['bundle_id'] = f'bundle_class_{class_num}_v1.2.1'
        files['manifest.json'] = json.dumps(manifest, ensure_ascii=False, indent=2).encode('utf-8')

        # Recompute checksums.json for all files except manifest.json & checksums.json
        checksums = {}
        for k, v in sorted(files.items()):
            if k in ('manifest.json', 'checksums.json'):
                continue
            checksums[k] = hashlib.sha256(v).hexdigest()
        files['checksums.json'] = json.dumps(checksums, indent=2).encode('utf-8')

        with zipfile.ZipFile(out_p, 'w', compression=zipfile.ZIP_DEFLATED) as zout:
            for k, v in sorted(files.items()):
                zout.writestr(k, v)

        zip_bytes = open(out_p, 'rb').read()
        zip_sha = hashlib.sha256(zip_bytes).hexdigest()
        zip_size = len(zip_bytes)
        storage_path = f'class_{class_num}/v1.2.1/class_{class_num}.zip'
        stats.append((class_id, out_p, zip_size, zip_sha, opts_kn_fixed, opts_hi_fixed, hints_kn_fixed, html_hi_added))

        sql_lines.append(
            f"UPDATE public.content_bundles SET status = 'archived' WHERE class_id = '{class_id}' AND status = 'published';"
        )
        sql_lines.append(
            f"INSERT INTO public.content_bundles (bundle_id, class_id, version, storage_path, file_size_bytes, sha256_hash, chapter_count, question_count, revision_page_count, audio_count, curriculum_coverage, included_subjects, status) "
            f"VALUES ('{manifest['bundle_id']}', '{class_id}', '1.2.1', '{storage_path}', {zip_size}, '{zip_sha}', "
            f"{manifest.get('chapter_count', 0)}, {manifest.get('question_count', 0)}, {manifest.get('revision_page_count', 0)}, 0, "
            f"'{manifest.get('curriculum_coverage', '')}', '{json.dumps(manifest.get('included_subjects', []))}', 'published') "
            f"ON CONFLICT (bundle_id) DO UPDATE SET storage_path = EXCLUDED.storage_path, file_size_bytes = EXCLUDED.file_size_bytes, sha256_hash = EXCLUDED.sha256_hash, status = 'published';"
        )

    with open(SQL_OUT, 'w', encoding='utf-8') as f:
        f.write('\n'.join(sql_lines) + '\n')

    for row in stats:
        print(f'{row[0]}: size={row[2]}, sha256={row[3]}, opts_kn_fixed={row[4]}, opts_hi_fixed={row[5]}, hints_kn_fixed={row[6]}, html_hi_added={row[7]}')

if __name__ == '__main__':
    main()
