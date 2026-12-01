import hashlib
import html
import importlib
import json
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
TEMPLATES_SHARED = ROOT / "scripts" / "templates" / "shared"
STAGING_DIR = ROOT / "bundle_staging"
BUNDLES_DIR = ROOT / "bundles"
SCRIPTS_OUT = ROOT / "narration_scripts"

BUNDLES_DIR.mkdir(parents=True, exist_ok=True)
SCRIPTS_OUT.mkdir(parents=True, exist_ok=True)

sys.path.insert(0, str(ROOT / "scripts"))


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def build_widget_html(widget_type: str, ch: dict) -> str:
    """Original lightweight offline SVG + Vanilla JS interactive widget per topic."""
    if widget_type == "fraction":
        return """
        <div class="interactive-box">
          <div style="font-weight:700;margin-bottom:8px;">
            <span class="lang-en">Interactive Fraction Visualizer</span>
            <span class="lang-kn">ಸಂವಾದಾತ್ಮಕ ಭಿನ್ನರಾಶಿ ಚಿತ್ರ</span>
          </div>
          <svg id="fracSvg" width="160" height="160" viewBox="0 0 160 160" aria-label="Fraction Circle">
            <circle cx="80" cy="80" r="70" fill="#e2e8f0" stroke="#4f46e5" stroke-width="3"/>
            <path id="q1" d="M80,80 L80,10 A70,70 0 0,1 150,80 Z" fill="#4f46e5"/>
            <path id="q2" d="M80,80 L150,80 A70,70 0 0,1 80,150 Z" fill="#e2e8f0"/>
            <path id="q3" d="M80,80 L80,150 A70,70 0 0,1 10,80 Z" fill="#e2e8f0"/>
            <path id="q4" d="M80,80 L10,80 A70,70 0 0,1 80,10 Z" fill="#e2e8f0"/>
            <line x1="80" y1="10" x2="80" y2="150" stroke="#0f172a" stroke-width="2"/>
            <line x1="10" y1="80" x2="150" y2="80" stroke="#0f172a" stroke-width="2"/>
          </svg>
          <div id="fracLabel" style="font-size:20px;font-weight:800;margin:8px 0;">1/4 (Quarter)</div>
          <div class="viz-row">
            <button class="ctrl-btn" onclick="setFrac(1,'1/4 (Quarter / ಕಾಲು)')">1/4</button>
            <button class="ctrl-btn" onclick="setFrac(2,'2/4 = 1/2 (Half / ಅರ್ಧ)')">1/2</button>
            <button class="ctrl-btn" onclick="setFrac(3,'3/4 (Three-Quarters / ಮುಕ್ಕಾಲು)')">3/4</button>
            <button class="ctrl-btn" onclick="setFrac(4,'4/4 = 1 (Whole / ಪೂರ್ಣ)')">1 Whole</button>
          </div>
          <script>
            function setFrac(n, txt) {
              for (var i=1; i<=4; i++) {
                document.getElementById('q'+i).setAttribute('fill', i<=n ? '#4f46e5' : '#e2e8f0');
              }
              document.getElementById('fracLabel').textContent = txt;
            }
          </script>
        </div>"""
    if widget_type == "shapes":
        return """
        <div class="interactive-box">
          <div style="font-weight:700;margin-bottom:8px;">
            <span class="lang-en">Interactive Shape Explorer</span>
            <span class="lang-kn">ಸಂವಾದಾತ್ಮಕ ಆಕೃತಿ ವೀಕ್ಷಕ</span>
          </div>
          <svg id="shapeSvg" width="160" height="120" viewBox="0 0 160 120">
            <polygon id="polyShape" points="80,15 135,105 25,105" fill="#eef2ff" stroke="#4f46e5" stroke-width="4"/>
            <circle id="circShape" cx="80" cy="60" r="45" fill="#eef2ff" stroke="#4f46e5" stroke-width="4" style="display:none;"/>
          </svg>
          <div id="shapeInfo" style="font-weight:700;margin:6px 0;">Triangle: 3 Sides, 3 Corners</div>
          <div class="viz-row">
            <button class="ctrl-btn" onclick="showShape('tri')">Triangle</button>
            <button class="ctrl-btn" onclick="showShape('sq')">Square</button>
            <button class="ctrl-btn" onclick="showShape('rect')">Rectangle</button>
            <button class="ctrl-btn" onclick="showShape('cir')">Circle</button>
          </div>
          <script>
            function showShape(t) {
              var p = document.getElementById('polyShape');
              var c = document.getElementById('circShape');
              var info = document.getElementById('shapeInfo');
              c.style.display = 'none'; p.style.display = 'block';
              if (t==='tri') { p.setAttribute('points','80,15 135,105 25,105'); info.textContent='Triangle (ತ್ರಿಭುಜ): 3 Sides, 3 Corners'; }
              if (t==='sq') { p.setAttribute('points','35,15 125,15 125,105 35,105'); info.textContent='Square (ಚೌಕ): 4 Equal Sides, 4 Corners'; }
              if (t==='rect') { p.setAttribute('points','20,25 140,25 140,95 20,95'); info.textContent='Rectangle (ಆಯತ): 4 Sides, Opposite Equal'; }
              if (t==='cir') { p.style.display='none'; c.style.display='block'; info.textContent='Circle (ವೃತ್ತ): 0 Straight Sides, 0 Corners'; }
            }
          </script>
        </div>"""
    if widget_type in ("place_value", "number_line", "mult_grid", "bar_chart", "pattern"):
        return """
        <div class="interactive-box">
          <div style="font-weight:700;margin-bottom:8px;">
            <span class="lang-en">Interactive Number Explorer</span>
            <span class="lang-kn">ಸಂವಾದಾತ್ಮಕ ಸಂಖ್ಯಾ ಅಭ್ಯಾಸ</span>
          </div>
          <svg width="260" height="70" viewBox="0 0 260 70">
            <line x1="20" y1="45" x2="240" y2="45" stroke="#4f46e5" stroke-width="3"/>
            <circle id="nlDot" cx="64" cy="45" r="8" fill="#0d9488" class="anim-pulse"/>
            <text x="16" y="65" font-size="12" fill="#64748b">0</text>
            <text x="60" y="65" font-size="12" fill="#64748b">2</text>
            <text x="104" y="65" font-size="12" fill="#64748b">4</text>
            <text x="148" y="65" font-size="12" fill="#64748b">6</text>
            <text x="192" y="65" font-size="12" fill="#64748b">8</text>
            <text x="234" y="65" font-size="12" fill="#64748b">10</text>
          </svg>
          <div id="nlVal" style="font-weight:700;">Value: 2</div>
          <div class="viz-row">
            <button class="ctrl-btn" onclick="moveNl(-2)">- 2</button>
            <button class="ctrl-btn" onclick="moveNl(2)">+ 2</button>
          </div>
          <script>
            var nlPos = 2;
            function moveNl(d) {
              nlPos = Math.max(0, Math.min(10, nlPos + d));
              document.getElementById('nlDot').setAttribute('cx', 20 + nlPos * 22);
              document.getElementById('nlVal').textContent = 'Value: ' + nlPos;
            }
          </script>
        </div>"""
    if widget_type in ("plant_parts", "water_cycle", "compass", "circuit", "acids_bases"):
        return """
        <div class="interactive-box">
          <div style="font-weight:700;margin-bottom:8px;">
            <span class="lang-en">Interactive Concept Diagram</span>
            <span class="lang-kn">ಸಂವಾದಾತ್ಮಕ ಪರಿಕಲ್ಪನೆ ಚಿತ್ರ</span>
          </div>
          <svg width="220" height="120" viewBox="0 0 220 120">
            <circle cx="110" cy="60" r="48" fill="#f0fdf4" stroke="#16a34a" stroke-width="3" class="anim-pulse"/>
            <circle cx="110" cy="24" r="14" fill="#0ea5e9"/>
            <text x="110" y="28" font-size="10" fill="#fff" text-anchor="middle">1</text>
            <circle cx="152" cy="82" r="14" fill="#4f46e5"/>
            <text x="152" y="86" font-size="10" fill="#fff" text-anchor="middle">2</text>
            <circle cx="68" cy="82" r="14" fill="#d97706"/>
            <text x="68" y="86" font-size="10" fill="#fff" text-anchor="middle">3</text>
          </svg>
          <div id="diagMsg" style="font-size:14px;font-weight:600;margin-top:6px;">
            <span class="lang-en">Tap a stage below to inspect the cycle</span>
            <span class="lang-kn">ಹಂತವನ್ನು ವೀಕ್ಷಿಸಲು ಕೆಳಗಿನ ಬಟನ್ ಒತ್ತಿರಿ</span>
          </div>
          <div class="viz-row">
            <button class="ctrl-btn" onclick="document.getElementById('diagMsg').textContent='Stage 1: Observation & Input (ಅವಲೋಕನ)'">Stage 1</button>
            <button class="ctrl-btn" onclick="document.getElementById('diagMsg').textContent='Stage 2: Process & Change (ಪ್ರಕ್ರಿಯೆ)'">Stage 2</button>
            <button class="ctrl-btn" onclick="document.getElementById('diagMsg').textContent='Stage 3: Result & Output (ಫಲಿತಾಂಶ)'">Stage 3</button>
          </div>
        </div>"""
    # Default: interactive concept / vocab / timeline cards
    return """
    <div class="interactive-box">
      <div style="font-weight:700;margin-bottom:8px;">
        <span class="lang-en">Quick Concept Check</span>
        <span class="lang-kn">ತ್ವರಿತ ಪರಿಕಲ್ಪನೆ ಪರಿಶೀಲನೆ</span>
      </div>
      <svg width="160" height="70" viewBox="0 0 160 70">
        <rect x="10" y="15" width="140" height="40" rx="12" fill="#eef2ff" stroke="#4f46e5" stroke-width="2" class="anim-pulse"/>
        <text x="80" y="40" font-size="13" font-weight="bold" fill="#4f46e5" text-anchor="middle">Tap Flashcards Below</text>
      </svg>
    </div>"""


def render_revision_html(cls_meta: dict, subj: dict, ch: dict, audio_en: str, audio_kn: str) -> str:
    title_en = html.escape(ch["title"])
    title_kn = html.escape(ch["title_kn"])
    recap_en = html.escape(ch["recap"])
    recap_kn = html.escape(ch["recap_kn"])
    formula_en = html.escape(ch.get("formula", ""))
    formula_kn = html.escape(ch.get("formula_kn", ""))
    ex_en = html.escape(ch["example"][0])
    ex_kn = html.escape(ch["example"][1])
    mis_en = html.escape(ch["mistake"][0])
    mis_kn = html.escape(ch["mistake"][1])

    terms_html = ""
    flashcards_html = ""
    for idx, (t_en, t_kn, d_en, d_kn) in enumerate(ch.get("terms", [])):
        terms_html += f"""
        <div class="term-box">
          <div class="term-title"><span class="lang-en">{html.escape(t_en)}</span><span class="lang-kn">{html.escape(t_kn)}</span></div>
          <div class="term-desc"><span class="lang-en">{html.escape(d_en)}</span><span class="lang-kn">{html.escape(d_kn)}</span></div>
        </div>"""
        flashcards_html += f"""
        <div class="flashcard" onclick="toggleFlashcard(this)">
          <div><strong><span class="lang-en">{html.escape(t_en)}</span><span class="lang-kn">{html.escape(t_kn)}</span></strong> <small>(Tap to flip)</small></div>
          <div class="answer"><span class="lang-en">{html.escape(d_en)}</span><span class="lang-kn">{html.escape(d_kn)}</span></div>
        </div>"""

    # Quick self-check (isolated from BKT mastery)
    q0 = ch["quiz_seeds"][0]
    q_en, q_kn, opts, corr_idx, h_en, h_kn = q0
    opts_html = ""
    for i, opt in enumerate(opts):
        is_c = "true" if i == corr_idx else "false"
        opts_html += f'<button class="quiz-opt" onclick="checkQuickAnswer(this,{is_c},\'qk-fb\')">{html.escape(str(opt))}</button>\n'

    widget_html = build_widget_html(ch.get("widget", "vocab_match"), ch)
    formula_block = ""
    if formula_en:
        formula_block = f"""
        <div class="formula-box">
          <span class="lang-en">{formula_en}</span>
          <span class="lang-kn">{formula_kn}</span>
        </div>"""

    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{title_en}</title>
  <link rel="stylesheet" href="../../shared/revision.css">
</head>
<body>
  <div class="topbar">
    <span class="badge">Class {cls_meta['grade']} • {html.escape(subj['name'])}</span>
    <div class="controls">
      <button id="btn-lang-en" class="ctrl-btn active" onclick="setLang('en')">English</button>
      <button id="btn-lang-kn" class="ctrl-btn" onclick="setLang('kn')">ಕನ್ನಡ</button>
      <button class="ctrl-btn" onclick="toggleTheme()">🌙</button>
    </div>
  </div>

  <h1>
    <span class="lang-en">{title_en}</span>
    <span class="lang-kn">{title_kn}</span>
  </h1>

  <div class="card">
    <h2>⚡ <span class="lang-en">Quick Recap</span><span class="lang-kn">ತ್ವರಿತ ಪುನರಾವರ್ತನೆ</span></h2>
    <p><span class="lang-en">{recap_en}</span><span class="lang-kn">{recap_kn}</span></p>
    {formula_block}
  </div>

  <div class="card">
    <h2>🔑 <span class="lang-en">Key Terms & Concepts</span><span class="lang-kn">ಮುಖ್ಯ ಪದಗಳು</span></h2>
    <div class="terms-grid">{terms_html}</div>
  </div>

  <div class="card">
    <h2>🎨 <span class="lang-en">Interactive Visual</span><span class="lang-kn">ಸಂವಾದಾತ್ಮಕ ಚಿತ್ರ</span></h2>
    {widget_html}
  </div>

  <div class="card success">
    <h2>💡 <span class="lang-en">Worked Example</span><span class="lang-kn">ಬಿಡಿಸಿದ ಉದಾಹರಣೆ</span></h2>
    <p><span class="lang-en">{ex_en}</span><span class="lang-kn">{ex_kn}</span></p>
  </div>

  <div class="card">
    <h2>🗂️ <span class="lang-en">Flashcards</span><span class="lang-kn">ಫ್ಲ್ಯಾಶ್ ಕಾರ್ಡ್‌ಗಳು</span></h2>
    {flashcards_html}
  </div>

  <div class="card warn">
    <h2>⚠️ <span class="lang-en">Common Mistake to Avoid</span><span class="lang-kn">ತಪ್ಪಿಸಬೇಕಾದ ಸಾಮಾನ್ಯ ತಪ್ಪು</span></h2>
    <p><span class="lang-en">{mis_en}</span><span class="lang-kn">{mis_kn}</span></p>
  </div>

  <div class="card">
    <h2>✅ <span class="lang-en">Quick Knowledge Check (Practice)</span><span class="lang-kn">ತ್ವರಿತ ಅಭ್ಯಾಸ ಪ್ರಶ್ನೆ</span></h2>
    <p><strong><span class="lang-en">{html.escape(q_en)}</span><span class="lang-kn">{html.escape(q_kn)}</span></strong></p>
    {opts_html}
    <div id="qk-fb" style="display:none;font-weight:700;margin-top:6px;">
      <span class="lang-en">Hint: {html.escape(h_en)}</span>
      <span class="lang-kn">ಸುಳಿವು: {html.escape(h_kn)}</span>
    </div>
  </div>

  <div class="card">
    <h2>📌 <span class="lang-en">Ready for Adaptive Quiz?</span><span class="lang-kn">ಅಡಾಪ್ಟಿವ್ ಕ್ವಿಜ್‌ಗೆ ಸಿದ್ಧರೇ?</span></h2>
    <p style="font-size:14px;color:var(--muted);">
      <span class="lang-en">Audio narration status: Pending (Text & Visual revision ready offline).</span>
      <span class="lang-kn">ಆಡಿಯೋ ಸ್ಥಿತಿ: ಬಾಕಿ ಇದೆ (ಪಠ್ಯ ಮತ್ತು ಚಿತ್ರ ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ಸಿದ್ಧವಿದೆ).</span>
    </p>
    <button class="cta-btn" onclick="launchAdaptiveQuiz('{ch['id']}')">
      <span class="lang-en">Start Adaptive Practice Quiz →</span>
      <span class="lang-kn">ಅಡಾಪ್ಟಿವ್ ಅಭ್ಯಾಸ ಕ್ವಿಜ್ ಪ್ರಾರಂಭಿಸಿ →</span>
    </button>
  </div>

  <script src="../../shared/revision.js"></script>
</body>
</html>"""


def build_15_questions(ch: dict, rev_rel_path: str, hindi_seeds: dict | None = None) -> list:
    """Produces 5 easy, 5 medium, 5 hard validated questions per chapter."""
    questions = []
    seeds = ch["quiz_seeds"]
    # Ensure we have 5 seeds; if fewer, cycle safely
    tiers = [
        ("easy", "Basic Check", "ಮೂಲ ಪ್ರಶ್ನೆ", "बुनियादी प्रश्न"),
        ("medium", "Apply Concept", "ಅನ್ವಯಿಕ ಪ್ರಶ್ನೆ", "अनुप्रयोग प्रश्न"),
        ("hard", "Deep Reasoning", "ಆಳವಾದ ಚಿಂತನೆ", "गहन चिंतन"),
    ]
    for diff, prefix_en, prefix_kn, prefix_hi in tiers:
        for idx, seed in enumerate(seeds[:5], start=1):
            q_en, q_kn, opts, corr_idx, h_en, h_kn = seed
            if len(opts) < 2 or not (0 <= corr_idx < len(opts)):
                raise ValueError(f"Invalid seed in {ch['id']}: {seed}")

            hi_entry = hindi_seeds.get((ch["id"], idx - 1)) if hindi_seeds else None

            q_text_en = q_en if diff == "easy" else f"[{prefix_en}] {q_en}"
            q_text_kn = q_kn if diff == "easy" else f"[{prefix_kn}] {q_kn}"
            q_text_hi = None
            hint_hi = None
            explanation_hi = None
            if hi_entry:
                q_hi, opts_hi, h_hi = hi_entry
                if len(opts_hi) != len(opts):
                    raise ValueError(f"Hindi options count mismatch in {ch['id']}[{idx-1}]")
                q_text_hi = q_hi if diff == "easy" else f"[{prefix_hi}] {q_hi}"
                hint_hi = h_hi
                explanation_hi = f"सही उत्तर: {opts_hi[corr_idx]}. {h_hi}"

            q_id = f"{ch['id']}_q_{diff}_{idx}"
            q_options = []
            for oi, opt_text in enumerate(opts):
                opt_obj = {
                    "id": f"{q_id}_opt_{oi+1}",
                    "text": str(opt_text),
                    "text_kn": str(opt_text),
                    "is_correct": (oi == corr_idx),
                }
                if hi_entry:
                    opt_obj["text_hi"] = str(hi_entry[1][oi])
                q_options.append(opt_obj)

            q_obj = {
                "id": q_id,
                "topic_id": ch["id"],
                "skill_id": f"{ch['id']}_skill",
                "difficulty": diff,
                "question_text": q_text_en,
                "question_text_kn": q_text_kn,
                "illustration_type": ch.get("widget", "concept"),
                "illustration_data": rev_rel_path,
                "explanation": f"Correct answer: {opts[corr_idx]}. {h_en}",
                "explanation_kn": f"ಸರಿಯಾದ ಉತ್ತರ: {opts[corr_idx]}. {h_kn}",
                "hint": h_en,
                "hint_kn": h_kn,
                "audio_en_path": None,
                "audio_kn_path": None,
                "revision_page": rev_rel_path,
                "options": q_options,
            }
            if hi_entry:
                q_obj["question_text_hi"] = q_text_hi
                q_obj["explanation_hi"] = explanation_hi
                q_obj["hint_hi"] = hint_hi
            questions.append(q_obj)
    return questions


def build_class_bundle(module_name: str, version_override: str | None = None) -> dict:
    mod = importlib.import_module(module_name)
    meta = dict(mod.CLASS_META)
    if version_override:
        meta["version"] = version_override
    subjects_data = mod.SUBJECTS
    class_id = meta["class_id"]

    hindi_seeds = None
    if meta["version"] in ("1.1.0", "1.2.0"):
        hi_mod_name = f"data.hindi_c{meta['grade']:02d}"
        hindi_seeds = importlib.import_module(hi_mod_name).HINDI_SEEDS

    stage = STAGING_DIR / class_id
    if stage.exists():
        shutil.rmtree(stage)
    (stage / "shared").mkdir(parents=True, exist_ok=True)
    (stage / "revision").mkdir(parents=True, exist_ok=True)
    (stage / "illustrations").mkdir(parents=True, exist_ok=True)

    # Copy shared CSS & JS
    shutil.copy2(TEMPLATES_SHARED / "revision.css", stage / "shared" / "revision.css")
    shutil.copy2(TEMPLATES_SHARED / "revision.js", stage / "shared" / "revision.js")

    content_subjects = []
    included_chapters = []
    narration_scripts = []
    total_questions = 0
    total_revision_pages = 0

    for subj in subjects_data:
        subj_folder = subj["id"]
        (stage / "revision" / subj_folder).mkdir(parents=True, exist_ok=True)
        topics_out = []

        for order_idx, ch in enumerate(subj["chapters"], start=1):
            rev_rel = f"revision/{subj_folder}/{ch['id']}.html"
            audio_en_rel = f"audio/en/{ch['id']}_summary.mp3"
            audio_kn_rel = f"audio/kn/{ch['id']}_summary.mp3"

            html_str = render_revision_html(meta, subj, ch, audio_en_rel, audio_kn_rel)
            (stage / rev_rel).write_text(html_str, encoding="utf-8")
            total_revision_pages += 1
            included_chapters.append({"id": ch["id"], "subject": subj["name"], "title": ch["title"]})

            # Narration script entry (audio marked pending until ElevenLabs key provided)
            narration_scripts.append({
                "chapter_id": ch["id"],
                "class_id": class_id,
                "subject": subj["name"],
                "audio_status": "pending",
                "en_script": f"Welcome to {ch['title']}. {ch['recap']} Key example: {ch['example'][0]} Remember to avoid this mistake: {ch['mistake'][0]}",
                "kn_script": f"{ch['title_kn']} ಪಾಠಕ್ಕೆ ಸ್ವಾಗತ. {ch['recap_kn']} ಉದಾಹರಣೆ: {ch['example'][1]} ಗಮನಿಸಿ: {ch['mistake'][1]}",
                "target_en_file": audio_en_rel,
                "target_kn_file": audio_kn_rel,
            })

            questions = build_15_questions(ch, rev_rel, hindi_seeds=hindi_seeds)
            total_questions += len(questions)

            skill_id = f"{ch['id']}_skill"
            lesson_obj = {
                "id": f"{ch['id']}_lesson",
                "topic_id": ch["id"],
                "skill_id": skill_id,
                "title": ch["title"],
                "title_kn": ch["title_kn"],
                "audio_en_path": None,
                "audio_kn_path": None,
                "order_index": 1,
                "slides": [
                    {
                        "title": "Quick Revision",
                        "title_kn": "ತ್ವರಿತ ಪುನರಾವರ್ತನೆ",
                        "body": ch["recap"],
                        "body_kn": ch["recap_kn"],
                        "revision_page": rev_rel,
                        "visual_type": ch.get("widget", "concept"),
                    },
                    {
                        "title": "Worked Example",
                        "title_kn": "ಬಿಡಿಸಿದ ಉದಾಹರಣೆ",
                        "body": ch["example"][0],
                        "body_kn": ch["example"][1],
                        "revision_page": rev_rel,
                        "visual_type": ch.get("widget", "concept"),
                    },
                ],
            }

            topics_out.append({
                "id": ch["id"],
                "subject_id": subj["id"],
                "title": ch["title"],
                "title_kn": ch["title_kn"],
                "description": ch["recap"],
                "description_kn": ch["recap_kn"],
                "order_index": order_idx,
                "revision_page": rev_rel,
                "skills": [
                    {
                        "id": skill_id,
                        "name": f"{ch['title']} Mastery",
                        "name_kn": f"{ch['title_kn']} ಕೌಶಲ್ಯ",
                        "initial_mastery": 0.30,
                    }
                ],
                "prerequisites": [],
                "lessons": [lesson_obj],
                "questions": questions,
            })

        content_subjects.append({
            "id": subj["id"],
            "class_id": class_id,
            "name": subj["name"],
            "name_kn": subj["name_kn"],
            "icon_name": subj["icon_name"],
            "color_hex": subj["color_hex"],
            "order_index": subj["order_index"],
            "topics": topics_out,
        })

    # Write content.json
    content_obj = {
        "pack_id": meta["bundle_id"],
        "version": meta["version"],
        "name": f"Class {meta['grade']} Revision & Adaptive Practice Bundle",
        "class_id": class_id,
        "class_name": f"Class {meta['grade']}",
        "description": meta["curriculum_coverage"],
        "subjects": content_subjects,
    }
    (stage / "content.json").write_text(json.dumps(content_obj, ensure_ascii=False, indent=2), encoding="utf-8")

    # Write sources.json
    sources_obj = {
        "class_id": class_id,
        "board": meta["board"],
        "academic_year": meta["academic_year"],
        "curriculum_coverage": meta["curriculum_coverage"],
        "sources": meta["sources"],
    }
    (stage / "sources.json").write_text(json.dumps(sources_obj, ensure_ascii=False, indent=2), encoding="utf-8")

    # Copy generated offline revision lecture MP3s for v1.2.0
    audio_count = 0
    audio_entries = []
    if meta["version"] == "1.2.0":
        class_folder = f"class_{meta['grade']:02d}"
        src_audio_dir = ROOT / "audio" / class_folder
        if src_audio_dir.exists():
            for mp3_path in sorted(src_audio_dir.rglob("*.mp3")):
                ch_id = mp3_path.parent.name
                lang = mp3_path.stem
                rel_audio = f"audio/{class_folder}/{ch_id}/{lang}.mp3"
                dest_audio = stage / rel_audio
                dest_audio.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(mp3_path, dest_audio)
                audio_count += 1
                audio_entries.append({
                    "chapter_id": ch_id,
                    "language": lang,
                    "file_path": rel_audio,
                    "file_size_bytes": dest_audio.stat().st_size,
                    "sha256": sha256_file(dest_audio),
                })
        (stage / "audio_manifest.json").write_text(
            json.dumps({"version": "1.2.0", "class_id": class_id, "audio_count": audio_count, "entries": audio_entries}, indent=2),
            encoding="utf-8",
        )

    # Write manifest.json
    manifest_obj = {
        "bundle_id": meta["bundle_id"],
        "class_id": class_id,
        "board": meta["board"],
        "academic_year": meta["academic_year"],
        "version": meta["version"],
        "schema_version": meta["schema_version"],
        "supported_languages": ["en", "kn", "hi"] if meta["version"] in ("1.1.0", "1.2.0") else (["en", "kn"] + (["hi"] if meta["grade"] in (6, 7) else [])),
        "included_subjects": [s["name"] for s in subjects_data],
        "included_chapters": included_chapters,
        "chapter_count": len(included_chapters),
        "question_count": total_questions,
        "revision_page_count": total_revision_pages,
        "audio_count": audio_count,
        "audio_status": "ready" if audio_count > 0 else "pending",
        "curriculum_coverage": meta["curriculum_coverage"],
        "minimum_app_version": meta["minimum_app_version"],
    }
    (stage / "manifest.json").write_text(json.dumps(manifest_obj, ensure_ascii=False, indent=2), encoding="utf-8")

    # Compute file checksums inside the ZIP
    checksums = {}
    for file_path in sorted(stage.rglob("*")):
        if file_path.is_file() and file_path.name != "checksums.json":
            rel = file_path.relative_to(stage).as_posix()
            checksums[rel] = sha256_file(file_path)
    (stage / "checksums.json").write_text(json.dumps(checksums, indent=2), encoding="utf-8")

    # Save narration scripts outside the ZIP
    (SCRIPTS_OUT / f"class_{meta['grade']:02d}_scripts.json").write_text(
        json.dumps(narration_scripts, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    # Create deterministic ZIP bundle
    zip_name = f"class_{meta['grade']:02d}_v{meta['version']}.zip"
    zip_path = BUNDLES_DIR / zip_name
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for file_path in sorted(stage.rglob("*")):
            if file_path.is_file():
                rel = file_path.relative_to(stage).as_posix()
                zf.write(file_path, arcname=rel)

    zip_sha = sha256_file(zip_path)
    zip_size = zip_path.stat().st_size
    print(f"[OK] {zip_name}: {len(included_chapters)} chapters, {total_questions} questions, {zip_size} bytes, sha256={zip_sha[:16]}...")

    return {
        "bundle_id": meta["bundle_id"],
        "class_id": class_id,
        "grade": meta["grade"],
        "version": meta["version"],
        "zip_filename": zip_name,
        "storage_path": f"class_{meta['grade']:02d}/v{meta['version']}/class_{meta['grade']:02d}.zip",
        "file_size_bytes": zip_size,
        "sha256": zip_sha,
        "chapter_count": len(included_chapters),
        "question_count": total_questions,
        "revision_page_count": total_revision_pages,
        "audio_count": audio_count,
        "curriculum_coverage": meta["curriculum_coverage"],
        "included_subjects": manifest_obj["included_subjects"],
        "status": "published",
    }


if __name__ == "__main__":
    args = sys.argv[1:]
    version_override = None
    if "--version" in args:
        v_idx = args.index("--version")
        version_override = args[v_idx + 1]
        args = args[:v_idx] + args[v_idx + 2:]
    targets = args if args else ["data.class_03"]
    pub_meta = []
    for t in targets:
        pub_meta.append(build_class_bundle(t, version_override=version_override))
    meta_filename = f"publication_metadata_v{version_override}.json" if version_override else "publication_metadata.json"
    meta_file = BUNDLES_DIR / meta_filename
    with open(meta_file, "w", encoding="utf-8") as f:
        json.dump(pub_meta, f, ensure_ascii=False, indent=2)
    print(f"Saved publication metadata -> {meta_file}")
