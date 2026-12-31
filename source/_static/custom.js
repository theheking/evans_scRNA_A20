// Fold code and long printed output on notebook pages, so the figures are what you see first.
document.addEventListener('DOMContentLoaded', function () {
  function fold(el, cls, label) {
    var d = document.createElement('details'); d.className = cls;
    var s = document.createElement('summary'); s.textContent = label;
    el.parentNode.insertBefore(d, el); d.appendChild(s); d.appendChild(el);
  }
  if (!document.querySelector('div.nboutput')) { return; }   // code-only pages stay open
  document.querySelectorAll('div.nbinput').forEach(function (el) { fold(el, 'nbcode', 'Show code'); });
  document.querySelectorAll('div.nboutput').forEach(function (el) {
    if (el.querySelector('img, table')) { return; }
    if (el.innerText.split('\n').length > 12) { fold(el, 'nboutput-text', 'Show printed output'); }
  });
});
