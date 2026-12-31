// Dessine les pictogrammes de l'interface et de la carte dans assets/interface/pictos (96 x 96).
//   node tools/pictos_interface.mjs
// Les symboles de lieux sont clairs : le jeu les teinte (voir Carte.COULEURS).
import { createRequire } from "module";
import { mkdirSync } from "fs";
import { dirname, join } from "path";
import { fileURLToPath } from "url";
const { chromium } = createRequire(import.meta.url)("playwright");
const dossier = join(dirname(fileURLToPath(import.meta.url)), "../assets/interface/pictos");
mkdirSync(dossier, { recursive: true });

const C = "#f6ecd6", S = "#b9ab90", N = "#1c130c";      // clair, ombre, encre
const p = (d, f = C, x = "") => `<path d="${d}" fill="${f}" ${x}/>`;
const trou = d => p(d, N, 'class="nu"');
const P = {
	// --- Lieux
	ville: p("M14 84V34h10v8h8v-8h8v-18h6v6h6v-6h6v18h8v8h8v-8h8v50z") + p("M58 84V34h8v8h8v-8h8v50z", S, 'class="nu"') + trou("M40 84V68a8 8 0 0 1 16 0v16z") + trou("M22 52h7v10h-7zM67 52h7v10h-7zM45 40h6v10h-6z"),
	village: p("M48 14 88 48H78v34H18V48H8z") + p("M48 14 88 48H78v34H58V40z", S, 'class="nu"') + trou("M40 82V60h16v22z"),
	metropole: p("M10 86V40l10-6 8 8v-26l12 8 6-6v30l8-6v-22l14 10v18l10-4 8 8v34z") + trou("M16 50h7v8h-7zM33 34h7v8h-7zM33 50h7v8h-7zM33 66h7v8h-7zM60 40h7v8h-7zM60 56h7v8h-7zM73 60h7v8h-7zM16 66h7v8h-7z"),
	aerodrome: p("M48 8c5 0 7 8 7 16v10l33 20v9L55 54v18l11 9v6l-18-5-18 5v-6l11-9V54L8 63v-9l33-20V24c0-8 2-16 7-16z"),
	grotte: p("M8 84c2-30 14-66 40-68 26 2 38 38 40 68z") + trou("M28 84c0-22 8-36 20-36s20 14 20 36z") + p("M36 50l4 14 4-15zM52 49l4 15 4-12z", C, 'class="nu"'),
	nid: p("M6 80C18 50 30 34 48 34s30 16 42 46z") + trou("M30 80c0-14 8-22 18-22s18 8 18 22z") + `<g class="nu" fill="#f6ecd6"><circle cx="41" cy="72" r="3.4"/><circle cx="55" cy="72" r="3.4"/></g>`,
	camp: p("M48 10c24 0 36 16 36 34 0 12-6 18-12 22v16H24V66c-6-4-12-10-12-22 0-18 12-34 36-34z") + trou("M24 46a10 10 0 1 0 20 0 10 10 0 1 0-20 0zM52 46a10 10 0 1 0 20 0 10 10 0 1 0-20 0zM48 56l6 10H42zM36 72h4v10h-4zM46 72h4v10h-4zM56 72h4v10h-4z"),
	infeste: p("M22 84V40c0-16 10-28 26-28s26 12 26 28v44z") + p("M12 80h72v10H12z", S) + trou("M44 26h8v12h11v8H52v24h-8V46H33v-8h11z"),
	repaire: p("M12 10l18 6 48 54-8 8L16 28z") + p("M84 10l-18 6-48 54 8 8 54-50z") + p("M58 66l8-8 8 8 12 12-10 10-12-14zM38 66l-8-8-8 8-12 12 10 10 12-14z", S),
	bagne: p("M8 34C28 12 68 12 88 34c-22-10-58-10-80 0z") + p("M43 22h10v64H43z", S) + `<g fill="none" stroke="${C}" stroke-width="6"><ellipse cx="24" cy="62" rx="12" ry="8"/><ellipse cx="72" cy="62" rx="12" ry="8"/></g>`,
	bivouac: p("M48 18 90 82H6z") + p("M48 18 90 82H62z", S, 'class="nu"') + trou("M48 44l14 38H34z") + `<path d="M48 22 40 8M48 22l8-14" stroke="${C}" stroke-width="5" stroke-linecap="round"/>`,
	arene: p("M6 40c0-14 19-24 42-24s42 10 42 24v36c-8 6-24 10-42 10S14 82 6 76z") + p("M16 40c0-8 14-14 32-14s32 6 32 14-14 13-32 13-32-5-32-13z", N, 'class="nu"') + trou("M14 78V64a5 5 0 0 1 10 0v17zM31 83V68a5 5 0 0 1 10 0v16zM55 84V68a5 5 0 0 1 10 0v15zM72 81V64a5 5 0 0 1 10 0v14z"),
	ruine: p("M14 82V34l12 6 8-14v22l12-6 6 14 14-8v14l16 6v14z") + trou("M24 56h9v12h-9zM50 64h9v9h-9z"),
	isole: p("M48 26 78 50v30H18V50z") + trou("M41 80V62h14v18z"),
	// --- Quêtes et repères
	quete: p("M37 6h22l-4 54H41z", "#ffc531") + p("M48 68a11 11 0 1 1 0 22 11 11 0 1 1 0-22z", "#ffc531") + p("M53 6h6l-4 54h-5z", "#d98a12", 'class="nu"'),
	annexe: p("M22 34C22 16 33 6 49 6s27 10 27 25c0 12-7 18-14 23-5 4-6 6-6 10v2H40v-5c0-9 4-14 11-19 5-4 8-6 8-11 0-6-4-9-10-9-7 0-11 4-11 12z", "#74d0f0") + p("M48 71a10 10 0 1 1 0 20 10 10 0 1 1 0-20z", "#74d0f0"),
	marqueur: p("M48 92C34 70 20 56 20 36a28 28 0 1 1 56 0c0 20-14 34-28 56z", "#e8478b") + `<circle cx="48" cy="36" r="11" fill="${C}" class="nu"/>`,
	appel: p("M48 6 92 84H4z", "#ea4a35") + p("M43 32h10l-2 28h-6zM48 65a5.500 5.500 0 1 1 0 11 5.500 5.500 0 1 1 0-11z", C, 'class="nu"'),
	joueur: p("M48 6 80 86 48 68 16 86z") + p("M48 6 80 86 48 68z", S, 'class="nu"'),
	base: p("M22 88V12h8v76z", S) + p("M30 14h50L68 31l12 17H30z"),
	vehicule: `<circle cx="48" cy="48" r="38" fill="${C}"/><circle cx="48" cy="48" r="25" fill="${N}" class="nu"/><circle cx="48" cy="48" r="16" fill="${C}" class="nu"/><circle cx="48" cy="48" r="5" fill="${N}" class="nu"/>`,
	patte: `<g fill="${C}"><path d="M48 46c14 0 26 14 26 26 0 10-9 14-15 12-7-2-15-2-22 0-6 2-15-2-15-12 0-12 12-26 26-26z"/><ellipse cx="18" cy="46" rx="9" ry="12"/><ellipse cx="78" cy="46" rx="9" ry="12"/><ellipse cx="36" cy="25" rx="9" ry="13"/><ellipse cx="60" cy="25" rx="9" ry="13"/></g>`,
	sac: p("M32 24a16 14 0 0 1 32 0h-8a8 7 0 0 0-16 0z", S) + p("M20 40c0-12 10-18 28-18s28 6 28 18v44H20z") + trou("M20 50h56v5H20z") + p("M32 58h32v20H32z", S),
	// --- Jauges
	vie: p("M48 86C24 66 10 52 10 34c0-13 9-22 20-22 8 0 14 4 18 11 4-7 10-11 18-11 11 0 20 9 20 22 0 18-14 32-38 52z", "#d8412f") + p("M22 34c0-7 4-11 9-12", "none", 'class="nu" stroke="#ffb7a0" stroke-width="6" stroke-linecap="round"'),
	souffle: p("M34 10h28v40l22 12c6 4 6 10 6 20H14V68c12-4 20-8 20-20z", "#c9a067") + p("M12 76h80v11H12z", "#7d5a35") + p("M42 24h18M42 34h18M42 44h18", "none", `class="nu" stroke="${N}" stroke-width="4"`),
	faim: p("M30 60 14 74c-6-1-10 4-7 9 2 3 5 3 6 3 0 6 8 8 11 2 2-3 1-6 0-7l15-13z", "#f3e6cd") + p("M36 66c-14-14-8-40 12-52 16-9 38 4 38 24 0 24-32 44-50 28z", "#c46f2c") + p("M48 28c6-6 14-8 20-5", "none", 'class="nu" stroke="#f3b36a" stroke-width="6" stroke-linecap="round"'),
	soif: p("M48 6c14 22 28 36 28 54a28 28 0 0 1-56 0C20 42 34 28 48 6z", "#4aa3d8") + p("M32 60c0 9 5 15 12 17", "none", 'class="nu" stroke="#c6ecff" stroke-width="6" stroke-linecap="round"'),
	chaleur: p("M52 4c4 20 30 30 30 56 0 18-14 32-34 32S14 78 14 60c0-14 8-20 14-32 4 6 6 10 8 16C46 34 52 22 52 4z", "#e6602a") + p("M50 44c2 12 14 16 14 30 0 9-7 15-16 15s-16-6-16-15c0-10 12-16 18-30z", "#ffc94a", 'class="nu"'),
	infection: `<g stroke="${N}" stroke-width="15" stroke-linecap="round"><path d="M48 12v72M12 48h72M23 23l50 50M73 23 23 73"/></g><g stroke="#94b53c" stroke-width="7" stroke-linecap="round" class="nu"><path d="M48 12v72M12 48h72M23 23l50 50M73 23 23 73"/></g><circle cx="48" cy="48" r="23" fill="#a9c94a"/><g fill="#4d6420" class="nu"><circle cx="40" cy="42" r="6"/><circle cx="57" cy="47" r="5"/><circle cx="46" cy="58" r="4.500"/></g>`,
	soleil: `<g stroke="${N}" stroke-width="16" stroke-linecap="round"><path d="M48 10v76M10 48h76M21 21l54 54M75 21 21 75"/></g><g stroke="#f0b33c" stroke-width="8" stroke-linecap="round" class="nu"><path d="M48 10v76M10 48h76M21 21l54 54M75 21 21 75"/></g><circle cx="48" cy="48" r="21" fill="#ffd363"/>`,
	lune: p("M62 8C36 12 24 30 24 48s14 38 42 38c-40 14-58-14-56-38C12 22 34 2 62 8z", "#dfe3ea", 'transform="translate(12 4)"'),
	temperature: p("M38 16a10 10 0 0 1 20 0v40a19 19 0 1 1-20 0z", "#efe4cc") + p("M44 34h8v26a11 11 0 1 1-8 0z", "#d8412f", 'class="nu"'),
	argent: p("M48 8 78 36 48 90 18 36z", "#6fd0c0") + p("M48 8 78 36H18z", "#b5f0e4", 'class="nu"') + p("M48 36 60 36 48 90z", "#4aa899", 'class="nu"'),
	munitions: p("M34 88V40c0-16 6-26 14-32 8 6 14 16 14 32v48z", "#c08a3c") + p("M34 40c0-16 6-26 14-32 8 6 14 16 14 32z", "#b0623a", 'class="nu"') + p("M30 78h36v10H30z", "#8d6427"),
};
const nav = await chromium.launch();
const page = await nav.newPage({ viewport: { width: 96, height: 96 } });
for (const [nom, corps] of Object.entries(P)) {
	await page.setContent(`<style>body{margin:0}svg{display:block}</style><svg width="96" height="96" viewBox="-4 -4 104 104" xmlns="http://www.w3.org/2000/svg">
<style>path,circle,ellipse{stroke-linejoin:round} g>path,svg>*{} .t :not(.nu):not(g):not(.nu *){stroke:${N};stroke-width:7;paint-order:stroke}</style>
<filter id="u" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency=".045" numOctaves="2" seed="4" result="b"/><feDisplacementMap in="SourceGraphic" in2="b" scale="4" result="d"/>
<feTurbulence type="fractalNoise" baseFrequency=".18" numOctaves="2" seed="9"/><feColorMatrix values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1.100 -.38" result="g"/><feComposite in="g" in2="d" operator="in" result="gg"/><feMerge><feMergeNode in="d"/><feMergeNode in="gg"/></feMerge></filter>
<g class="t" filter="url(#u)" fill="none">${corps}</g></svg>`);
	await page.screenshot({ path: join(dossier, nom + ".png"), omitBackground: true });
}
await nav.close();
