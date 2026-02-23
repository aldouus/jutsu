import { generateManifest } from "material-icon-theme";
import * as fs from "node:fs";
import * as path from "node:path";

const manifest = generateManifest();
const iconsDir = path.resolve("node_modules/material-icon-theme/icons");
const destDir = path.resolve("public/file-icons");

fs.mkdirSync(destDir, { recursive: true });

// Collect all referenced icon names from the manifest
const referencedIcons = new Set<string>();

for (const name of Object.values(manifest.fileNames ?? {})) {
  referencedIcons.add(name);
}
for (const name of Object.values(manifest.fileExtensions ?? {})) {
  referencedIcons.add(name);
}
for (const name of Object.values(manifest.folderNames ?? {})) {
  referencedIcons.add(name);
  referencedIcons.add(`${name}-open`);
}
for (const name of Object.values(manifest.languageIds ?? {})) {
  referencedIcons.add(name);
}

// Always include defaults
referencedIcons.add("file");
referencedIcons.add("folder");
referencedIcons.add("folder-open");

// Copy referenced SVGs
const svgFiles = fs.readdirSync(iconsDir).filter((f) => f.endsWith(".svg"));
let copied = 0;

for (const file of svgFiles) {
  const iconName = file.replace(".svg", "");
  if (referencedIcons.has(iconName)) {
    fs.copyFileSync(path.join(iconsDir, file), path.join(destDir, file));
    copied++;
  }
}

console.log(
  `Copied ${copied} of ${svgFiles.length} SVGs to public/file-icons/`,
);

// Generate the mapping as a TypeScript module
const mapping = {
  fileNames: manifest.fileNames ?? {},
  fileExtensions: manifest.fileExtensions ?? {},
  folderNames: manifest.folderNames ?? {},
  languageIds: manifest.languageIds ?? {},
};

fs.writeFileSync(
  path.resolve("lib/file-icon-map.json"),
  JSON.stringify(mapping),
);

console.log("Generated lib/file-icon-map.json");
