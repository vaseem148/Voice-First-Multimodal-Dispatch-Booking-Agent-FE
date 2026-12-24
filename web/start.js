// Runs before the first paint: gives the page the language and the colours that the app will have a moment later, takes the letter away when
// the app is there, and says so when it cannot be loaded.
(() => {
  const page = document.documentElement;
  const arabic = /^\/ar(\/|$)/.test(location.pathname);
  const words = arabic
    ? { title: 'نداء، مساعدة في البيت وعلى الطريق في دبي', failed: 'لم يكتمل التحميل. تحقق من اتصالك وحاول مجدداً.', again: 'حاول مجدداً' }
    : { failed: 'Nida could not be loaded. Check your connection and try again.', again: 'Try again' };
  if (arabic) {
    page.lang = 'ar';
    page.dir = 'rtl';
    document.title = words.title;
  }

  // What lib/app/choices.dart keeps: "morning", "evening", or nothing when the device decides.
  let look;
  try {
    look = JSON.parse(localStorage.getItem('nida.look'));
  } catch {
    // Without storage the device decides.
  }
  if (look === 'morning' || look === 'evening') {
    page.dataset.look = look;
    for (const meta of document.querySelectorAll('meta[name=theme-color]')) meta.content = look === 'evening' ? '#11153A' : '#FFF8F1';
  }

  const fail = () => {
    const splash = document.getElementById('splash');
    if (!splash || splash.classList.contains('failed')) return;
    splash.classList.add('failed');
    splash.setAttribute('role', 'alert');
    const text = document.createElement('p');
    text.textContent = words.failed;
    const again = document.createElement('button');
    again.textContent = words.again;
    again.onclick = () => location.reload();
    splash.append(text, again);
  };
  const broken = (event) => {
    if (event.target instanceof HTMLScriptElement) fail();
  };
  // Scripts report to the window only on the way down.
  addEventListener('error', broken, true);
  addEventListener('unhandledrejection', fail);

  addEventListener('flutter-first-frame', () => {
    removeEventListener('error', broken, true);
    removeEventListener('unhandledrejection', fail);
    const splash = document.getElementById('splash');
    splash.classList.add('gone');
    setTimeout(() => splash.remove(), 300);
  }, { once: true });
})();
