/// Strict @gmail.com validation rules shared across Owner registration and Gmail-change settings.
String? validateStrictGmailAddress(
  String? value, {
  String emptyMessage = 'Please enter your @gmail.com email address',
}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return emptyMessage;
  }

  final lower = trimmed.toLowerCase();
  final atIndex = lower.indexOf('@');
  if (atIndex <= 0 ||
      atIndex >= lower.length - 1 ||
      lower.indexOf('@', atIndex + 1) >= 0) {
    return 'Please enter a valid @gmail.com address';
  }

  final localPart = lower.substring(0, atIndex);
  final domain = lower.substring(atIndex + 1);
  if (_gmailTypoDomains.contains(domain)) {
    return 'Did you mean @gmail.com? Only @gmail.com emails are allowed';
  }
  if (domain != 'gmail.com') {
    return 'Only @gmail.com email addresses are allowed';
  }

  final plusIndex = localPart.indexOf('+');
  final baseLocal =
      plusIndex >= 0 ? localPart.substring(0, plusIndex) : localPart;
  if (baseLocal.length < 6 ||
      baseLocal.length > 30 ||
      baseLocal.startsWith('.') ||
      baseLocal.endsWith('.') ||
      baseLocal.contains('..') ||
      !_gmailAllowedCharsRegex.hasMatch(baseLocal)) {
    return 'Gmail usernames must be 6–30 characters using letters, numbers, or single periods';
  }
  return null;
}

final RegExp _gmailAllowedCharsRegex = RegExp(r'^[a-z0-9.]+$');

const Set<String> _gmailTypoDomains = {
  'gamil.com',
  'gmial.com',
  'gmal.com',
  'gmai.com',
  'gmali.com',
  'gmaul.com',
  'gmaill.com',
  'gmil.com',
  'gimail.com',
  'gmeil.com',
  'gnail.com',
  'gmail.co',
  'gmail.cm',
  'gmail.con',
  'gmail.om',
  'gmail.co.uk',
};
