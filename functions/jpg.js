import sharp from 'sharp';

/** Square JPG of 1000 x 1000, complete and with white around it. Meta asks for at least 500 x 500. */
export const toJpg = (content) =>
  sharp(content).rotate().resize(1000, 1000, { fit: 'contain', background: '#fff' }).flatten({ background: '#fff' }).jpeg({ quality: 85 }).toBuffer();
