ALTER TABLE producto
  ADD COLUMN imagen_data MEDIUMBLOB NULL AFTER imagen_url,
  ADD COLUMN imagen_mime VARCHAR(100) NULL AFTER imagen_data;
