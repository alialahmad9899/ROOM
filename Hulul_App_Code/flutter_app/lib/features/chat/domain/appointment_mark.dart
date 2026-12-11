/// Round 13 (owner 2026-12-03): what a person sends for ONE appointment is a
/// normal chat message with this hidden mark in front. No new table, and it
/// stays visible in the conversation with a "for appointment" tag.
library;

final _mark = RegExp(r'^\[Termin:([^\]\s]+)\] ?');

String appointmentMark(String bookingId) => '[Termin:$bookingId]';

/// The booking a message belongs to, or null.
String? appointmentOf(String body) => _mark.firstMatch(body)?[1];

/// The text without the mark: what a person reads.
String withoutAppointmentMark(String body) => body.replaceFirst(_mark, '');

/// [text] marked for [bookingId].
String forAppointment(String bookingId, String text) =>
    '${appointmentMark(bookingId)} ${text.trim()}'.trim();
