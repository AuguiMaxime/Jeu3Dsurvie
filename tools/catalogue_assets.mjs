// Réunit les modèles choisis par catalogue_assets.py : un seul GLB par pack, un nœud par modèle, couleurs salies une fois pour toutes.
//   cd DOSSIER_NPM/tools && node catalogue_assets.mjs DOSSIER_NPM DOSSIER_DU_JEU
import {Document, NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize, mergeDocuments, dedup, prune, unpartition, textureCompress} from '@gltf-transform/functions';
import {MeshoptDecoder} from 'meshoptimizer';import sharp from 'sharp';import fs from 'fs';
await MeshoptDecoder.ready;
const [npm, jeu] = process.argv.slice(2);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder': MeshoptDecoder});
const OU = {'lowpoly': 'nf/package/library/lowpoly'};
for (const s of ['kaykit-furniture','kaykit-restaurant','kenney-furniture','tiny-treats']) OU[s] = 'n3/package/files/' + s;
const lin = c => c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4, srgb = c => c <= 0.0031308 ? c * 12.92 : 1.055 * c ** (1 / 2.4) - 0.055;
const salir = c => { const g = 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]; return [0.80, 0.77, 0.71].map((t, i) => Math.min(1, (g + (c[i] - g) * 0.62) * t)); };
// Kenney Nature a des verts d'eau, des bois roses et des pierres blanches : on les ramène aux couleurs du jeu
const nature = c => {
  const M = Math.max(...c), m = Math.min(...c), d = M - m, st = M ? d / M : 0; let h = d ? (M === c[0] ? ((c[1] - c[2]) / d + 6) % 6 : M === c[1] ? (c[2] - c[0]) / d + 2 : (c[0] - c[1]) / d + 4) / 6 : 0;
  if (h > 0.36 && h < 0.55 && st > 0.3) return [0.42 * M, 0.56 * M, 0.27 * M];
  if (h < 0.11 && st > 0.3 && c[1] > 0.3) return [0.60 * M, 0.45 * M, 0.31 * M];
  if (st < 0.2 && M > 0.65) return [0.60 * M, 0.60 * M, 0.58 * M];
  return c;
};
const choix = JSON.parse(fs.readFileSync(npm + '/choix.json'));
for (const [pack, {src, l}] of Object.entries(choix)) {
  const doc = new Document(); const scene = doc.createScene(pack); doc.getRoot().setDefaultScene(scene);
  for (const nom of l) {
    const d = await io.read(`${npm}/${OU[src] ?? 'nd/package/files/' + src}/${nom}.glb`);
    await d.transform(dequantize());
    for (const a of d.getRoot().listAnimations()) a.dispose();
    for (const s of d.getRoot().listSkins()) s.dispose();
    const avant = new Set(doc.getRoot().listScenes());
    mergeDocuments(doc, d);
    const n = doc.createNode(nom); scene.addChild(n);
    for (const s of doc.getRoot().listScenes()) if (!avant.has(s)) { for (const e of s.listChildren()) n.addChild(e); s.dispose(); }
  }
  for (const e of doc.getRoot().listExtensionsUsed()) if (e.extensionName !== 'KHR_texture_transform' && e.extensionName !== 'KHR_materials_unlit') e.dispose();
  for (const p of doc.getRoot().listMeshes().flatMap(m => m.listPrimitives())) for (const s of p.listSemantics()) if (/TANGENT|COLOR|JOINTS|WEIGHTS|TEXCOORD_[1-9]/.test(s)) p.setAttribute(s, null);
  const racines = new Set(scene.listChildren()); for (const n of doc.getRoot().listNodes()) if (!racines.has(n)) n.setName("m");        // les noms doivent être uniques dans tout le fichier
  await doc.transform(dedup(), prune(), unpartition());
  for (const m of doc.getRoot().listMaterials()) { const c = m.getBaseColorFactor(); if (!m.getBaseColorTexture()) m.setBaseColorFactor([...salir((pack === 'nature' ? nature : x => x)(c.slice(0, 3).map(srgb))).map(lin), c[3]]); m.setRoughnessFactor(Math.max(0.8, m.getRoughnessFactor())); m.setMetallicFactor(0); }
  for (const t of doc.getRoot().listTextures()) {
    const {data, info} = await sharp(t.getImage()).ensureAlpha().raw().toBuffer({resolveWithObject: true});
    for (let i = 0; i < data.length; i += 4) { const c = salir([data[i] / 255, data[i + 1] / 255, data[i + 2] / 255]); for (let k = 0; k < 3; k++) data[i + k] = c[k] * 255; }
    t.setImage(await sharp(data, {raw: info}).png({compressionLevel: 9}).toBuffer()).setMimeType('image/png').setURI('');
  }
  const f = `${jeu}/assets/models/packs/${pack}.glb`;
  await io.write(f, doc);
  console.log(pack, l.length, (fs.statSync(f).size / 1e6).toFixed(1) + ' Mo', 'textures', doc.getRoot().listTextures().length, 'matières', doc.getRoot().listMaterials().length);
}
