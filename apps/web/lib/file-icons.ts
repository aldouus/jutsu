import iconMap from "./file-icon-map.json";

const { fileNames, fileExtensions, folderNames, languageIds } = iconMap as {
  fileNames: Record<string, string>;
  fileExtensions: Record<string, string>;
  folderNames: Record<string, string>;
  languageIds: Record<string, string>;
};

// Maps file extensions to language IDs for extensions not covered by
// fileExtensions directly. The languageIds map uses full language names
// (e.g. "typescript") as keys, not short extensions (e.g. "ts").
const extensionToLanguage: Record<string, string> = {
  ts: "typescript",
  mts: "typescript",
  cts: "typescript",
  js: "javascript",
  mjs: "javascript",
  cjs: "javascript",
  yml: "yaml",
  htm: "html",
};

function getFileExtensions(fileName: string): string[] {
  const lower = fileName.toLowerCase();
  const extensions: string[] = [];
  for (let i = 0; i < lower.length; i++) {
    if (lower[i] === ".") {
      extensions.push(lower.slice(i + 1));
    }
  }
  return extensions;
}

export function getFileIconName(fileName: string): string {
  const lower = fileName.toLowerCase();

  if (fileNames[fileName]) return fileNames[fileName];
  if (fileNames[lower]) return fileNames[lower];

  const extensions = getFileExtensions(fileName);
  for (const ext of extensions) {
    if (fileExtensions[ext]) return fileExtensions[ext];
  }

  for (const ext of extensions) {
    if (languageIds[ext]) return languageIds[ext];
    const langId = extensionToLanguage[ext];
    if (langId && languageIds[langId]) return languageIds[langId];
  }

  return "file";
}

export function getFolderIconName(folderName: string): string {
  const lower = folderName.toLowerCase();

  if (folderNames[folderName]) return folderNames[folderName];
  if (folderNames[lower]) return folderNames[lower];

  return "folder";
}

export function getIconPath(iconName: string): string {
  return `/file-icons/${iconName}.svg`;
}
