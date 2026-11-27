-- Migration 013: the offer bar belongs to a coupon
--
-- The offer bar used to be its own form at the top of /admin/coupons.php,
-- with a free-text "code to show". Nothing checked that code existed, so
-- it was possible to advertise a code checkout didn't recognize, and the
-- bar stayed up after the sale ended until someone remembered to untick it.
--
-- Now the bar's settings live on the coupon it advertises. The bar shows
-- only while that coupon is usable (active, not expired, not used up), so
-- it comes down by itself when the sale ends. At most one coupon has
-- promo_on = 1 at a time; the admin enforces that on save.
--
-- Carry-over: if the old bar's code matches a coupon, that coupon takes
-- the old text, color, link and on/off. Then the old site_settings rows
-- are removed. Safe on a fresh install (nothing matches).

SET NAMES utf8mb4;

ALTER TABLE coupons
  ADD COLUMN promo_on      TINYINT(1)   NOT NULL DEFAULT 0        AFTER active,
  ADD COLUMN promo_text    VARCHAR(240) DEFAULT NULL              AFTER promo_on,
  ADD COLUMN promo_palette VARCHAR(20)  NOT NULL DEFAULT 'cherry' AFTER promo_text,
  ADD COLUMN promo_link    VARCHAR(255) DEFAULT NULL              AFTER promo_palette;

UPDATE coupons c
  JOIN site_settings sc ON sc.setting_key = 'promo_code'
                         AND UPPER(TRIM(sc.setting_value)) = c.code
  LEFT JOIN site_settings txt ON txt.setting_key = 'promo_text'
  LEFT JOIN site_settings pal ON pal.setting_key = 'promo_palette'
  LEFT JOIN site_settings lnk ON lnk.setting_key = 'promo_link'
  LEFT JOIN site_settings onn ON onn.setting_key = 'promo_on'
   SET c.promo_text    = NULLIF(TRIM(txt.setting_value), ''),
       c.promo_palette = COALESCE(NULLIF(pal.setting_value, ''), 'cherry'),
       c.promo_link    = NULLIF(TRIM(lnk.setting_value), ''),
       c.promo_on      = IF(onn.setting_value = '1' AND TRIM(COALESCE(txt.setting_value, '')) <> '', 1, 0);

DELETE FROM site_settings
 WHERE setting_key IN ('promo_on', 'promo_text', 'promo_code', 'promo_palette', 'promo_link');

-- Verify after running:
--   SELECT code, active, expires_at, promo_on, promo_text, promo_palette, promo_link FROM coupons;
