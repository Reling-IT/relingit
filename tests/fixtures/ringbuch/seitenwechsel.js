// Prüft den Seitenwechsel aus ringbuch/ringbuch.js (Funktion fuelle) in Node.js, ohne Browser.
// Aufruf: node seitenwechsel.js <ringbuch.js> <Fall>. Exit 0 = in Ordnung.
// Nachgebaut ist nur, was fuelle benutzt; "passt" zählt Zeichen statt Zeilen.
'use strict';
const fs = require('fs');
class Knoten {
  constructor(name, daten) { this.nodeName = name; this.nodeType = name === '#text' ? 3 : 1; this.data = daten; this.childNodes = []; this.klassen = []; this.parent = null; }
  append(...neu) { for (const k of neu) { k.remove(); k.parent = this; this.childNodes.push(k); } }
  prepend(...neu) { const alt = [...this.childNodes]; this.append(...neu, ...alt); }
  remove() { if (this.parent) this.parent.childNodes = this.parent.childNodes.filter(k => k !== this); this.parent = null; }
  replaceChildren() { for (const k of [...this.childNodes]) k.remove(); }
  cloneNode() { const k = new Knoten(this.nodeName); k.klassen = [...this.klassen]; return k; }
  removeAttribute() {}
  get classList() { return { add: k => this.klassen.push(k) }; }
  get firstChild() { return this.childNodes[0] ?? null; }
  get lastChild() { return this.childNodes.at(-1) ?? null; }
  get lastElementChild() { return this.childNodes.filter(k => k.nodeType === 1).at(-1) ?? null; }
  get nextSibling() { const g = this.parent?.childNodes ?? []; return g[g.indexOf(this) + 1] ?? null; }
  get textContent() { return this.nodeType === 3 ? this.data : this.childNodes.map(k => k.textContent).join(''); }
  matches(auswahl) { return auswahl.split(',').some(a => a[0] === '.' ? this.klassen.includes(a.slice(1)) : a.toUpperCase() === this.nodeName); }
}
const text = t => new Knoten('#text', t);
const el = (name, ...kinder) => { const k = new Knoten(name.toUpperCase()); k.append(...kinder.map(x => typeof x === 'string' ? text(x) : x)); return k; };

const quelle = fs.readFileSync(process.argv[2], 'utf8');
const [von, bis] = [quelle.indexOf('const GANZ ='), quelle.indexOf('const laenge =')];
if (von < 0 || bis < von) throw new Error('fuelle in ringbuch.js nicht gefunden');
const fuelle = new Function('document', quelle.slice(von, bis) + '\nreturn fuelle;')({ createTextNode: text });

// Teilt einen Absatz auf; je Seite passen so viele Zeichen (Leerraum am Zeilenende zählt wie im Browser nicht).
function seiten(absatz, zeichen) {
  const aus = []; let rest = absatz;
  while (rest) { if (aus.length > 99) throw new Error('kein Ende'); const s = el('div'); rest = fuelle(s, rest, () => s.textContent.trimEnd().length <= zeichen); aus.push(s.textContent); }
  return aus;
}
const glatt = t => t.replace(/\s+/g, ' ').trim();
const faelle = {
  // Vor kursivem oder fettem Text blieb das Leerzeichen weg, wenn der Textteil davor über den Seitenwechsel ging.
  leerzeichen() {
    const bau = () => el('p', 'Eins zwei drei vier fünf sechs sieben acht neun zehn elf zwölf. Ganz unten steht die Zeile ', el('i', 'Letzte Übung'), ' und danach geht es noch ein gutes Stück weiter.');
    for (let n = 30; n < 150; n++) {
      const s = seiten(bau(), n), ist = s.map(glatt).join(' '), soll = glatt(bau().textContent);
      if (ist !== soll) throw new Error(`${n} Zeichen je Seite: ${JSON.stringify(s)}`);
    }
  },
};
faelle[process.argv[3]]();
