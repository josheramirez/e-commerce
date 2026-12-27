/**
 * File of Storage that an address like /photos/Products/Images/a.webp asks for.
 * Null if it isn't a photo of the store: the ones of the profiles must not stay in the servers of Hosting.
 */
export function photoPath(path) {
  try {
    const file = decodeURIComponent(path).match(/^\/photos\/((?:Products|Categories|Brands|Banners)\/.+)$/s)?.[1];
    return file && !file.split('/').some((part) => ['', '.', '..'].includes(part)) ? file : null;
  } catch {
    return null; // Badly written address
  }
}

/** Address of the same photo in Storage */
export const storageUrl = (bucket, file) =>
  `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encodeURIComponent(file)}?alt=media`;
