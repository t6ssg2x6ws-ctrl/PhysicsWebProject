const MAX_CARD_BASE64_LENGTH = 5000000;
const MAX_CARD_DIMENSION = 1536;
const CERTIFICATE_SENDER = 'chamberofsecretcodes.id@gmail.com';
const EMAIL_PATTERN = /^[a-z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-z0-9-]+(?:\.[a-z0-9-]+)+$/i;

function doPost(event) {
  const source = event && event.postData && event.postData.contents;
  if (!source || source.length > MAX_CARD_BASE64_LENGTH + 512) {
    return mailResult_(false, 'invalid_request');
  }

  let recipient;
  let card;
  try {
    const request = JSON.parse(source);
    recipient = typeof request.email === 'string' ? request.email.trim() : '';
    if (recipient.length > 254 || !EMAIL_PATTERN.test(recipient) ||
        typeof request.card_png !== 'string' || request.card_png.length > MAX_CARD_BASE64_LENGTH) {
      return mailResult_(false, 'invalid_request');
    }
    card = Utilities.base64Decode(request.card_png);
  } catch (_) {
    return mailResult_(false, 'invalid_request');
  }

  if (!isCardPng_(card)) {
    return mailResult_(false, 'invalid_certificate');
  }

  const key = Utilities.base64EncodeWebSafe(
    Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, recipient.toLowerCase())
  );
  const fingerprint = Utilities.base64EncodeWebSafe(
    Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, card)
  );
  const cache = CacheService.getScriptCache();
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(5000)) {
    return mailResult_(false, 'busy');
  }

  try {
    if (Session.getEffectiveUser().getEmail().toLowerCase() !== CERTIFICATE_SENDER) {
      return mailResult_(false, 'sender_account');
    }
    if (cache.get(key + fingerprint)) {
      return mailResult_(true);
    }
    if (cache.get(key)) {
      return mailResult_(false, 'recipient_cooldown');
    }
    if (MailApp.getRemainingDailyQuota() < 1) {
      return mailResult_(false, 'quota');
    }

    MailApp.sendEmail({
      to: recipient,
      subject: 'Your Hogwarts Student ID Certificate',
      body: 'Thank you for playing Chamber of Secret Codes! Your personalized Hogwarts Student ID certificate is attached.',
      name: 'Chamber of Secret Codes',
      attachments: [Utilities.newBlob(card, 'image/png', 'hogwarts_id_certificate.png')]
    });
    cache.put(key + fingerprint, 'sent', 600);
    cache.put(key, 'sent', 60);
    return mailResult_(true);
  } catch (_) {
    return mailResult_(false, 'mail_failed');
  } finally {
    lock.releaseLock();
  }
}

function isCardPng_(bytes) {
  const pngHeader = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82];
  if (bytes.length < 33 || !pngHeader.every((value, index) => (bytes[index] & 255) === value)) {
    return false;
  }
  const width = readUInt32_(bytes, 16);
  const height = readUInt32_(bytes, 20);
  return width > 0 && height > 0 && width <= MAX_CARD_DIMENSION && height <= MAX_CARD_DIMENSION &&
    Math.abs(width - 1.5 * height) <= 3;
}

function readUInt32_(bytes, offset) {
  return (bytes[offset] & 255) * 16777216 + (bytes[offset + 1] & 255) * 65536 +
    (bytes[offset + 2] & 255) * 256 + (bytes[offset + 3] & 255);
}

function mailResult_(ok, error) {
  const result = ok ? { ok: true } : { ok: false, error: error };
  return ContentService.createTextOutput(JSON.stringify(result))
    .setMimeType(ContentService.MimeType.JSON);
}
