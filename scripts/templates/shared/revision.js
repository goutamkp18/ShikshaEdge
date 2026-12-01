(function() {
  const urlParams = new URLSearchParams(window.location.search);
  let currentLang = urlParams.get('lang') || 'en';
  let isDark = urlParams.get('theme') === 'dark';

  function applyState() {
    document.body.classList.toggle('kn', currentLang === 'kn');
    document.body.classList.toggle('dark', isDark);
    const btnEn = document.getElementById('btn-lang-en');
    const btnKn = document.getElementById('btn-lang-kn');
    if (btnEn) btnEn.classList.toggle('active', currentLang !== 'kn');
    if (btnKn) btnKn.classList.toggle('active', currentLang === 'kn');
  }

  window.setLang = function(lang) {
    currentLang = lang;
    applyState();
  };

  window.toggleTheme = function() {
    isDark = !isDark;
    applyState();
  };

  window.toggleFlashcard = function(el) {
    el.classList.toggle('flipped');
  };

  window.checkQuickAnswer = function(btn, isCorrect, feedbackId) {
    const parent = btn.parentElement;
    const buttons = parent.querySelectorAll('.quiz-opt');
    buttons.forEach(b => {
      b.disabled = true;
      b.classList.remove('correct', 'wrong');
    });
    btn.classList.add(isCorrect ? 'correct' : 'wrong');
    const fb = document.getElementById(feedbackId);
    if (fb) {
      fb.style.display = 'block';
      fb.style.color = isCorrect ? 'var(--success)' : 'var(--danger)';
    }
  };

  window.launchAdaptiveQuiz = function(topicId) {
    if (window.ShikshaBridge && typeof window.ShikshaBridge.postMessage === 'function') {
      window.ShikshaBridge.postMessage(JSON.stringify({ action: 'open_quiz', topicId: topicId }));
    } else {
      alert('Adaptive Quiz Ready: ' + topicId);
    }
  };

  window.playRevisionAudio = function(audioPath) {
    if (window.ShikshaBridge && typeof window.ShikshaBridge.postMessage === 'function') {
      window.ShikshaBridge.postMessage(JSON.stringify({ action: 'play_audio', path: audioPath }));
    }
  };

  document.addEventListener('DOMContentLoaded', applyState);
})();
