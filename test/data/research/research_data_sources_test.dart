import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/research/research_data_sources.dart';

void main() {
  test('parses GDELT metadata and does not invent publisher publication time', () {
    final rows = GdeltDocNewsSource.parseArticlesJson(
      '''
      {
        "articles": [
          {
            "url": "https://news.example.com/article/1",
            "title": "Central bank leaves rates unchanged",
            "seendate": "20261215T075000Z",
            "domain": "news.example.com",
            "language": "English",
            "sourcecountry": "United States"
          }
        ]
      }
      ''',
      receivedAtUtc: DateTime.utc(2026, 12, 15, 8),
    );

    expect(rows, hasLength(1));
    expect(rows.single.publishedAtUtc, isNull);
    expect(
      rows.single.providerObservedAtUtc,
      DateTime.utc(2026, 12, 15, 7, 50),
    );
    expect(rows.single.receivedAtUtc, DateTime.utc(2026, 12, 15, 8));
    expect(rows.single.publisherDomain, 'news.example.com');
    expect(rows.single.metadataJson, contains('"articleBodyStored":false'));
  });

  test('rejects malformed or non-http GDELT article URLs', () {
    expect(
      () => GdeltDocNewsSource.parseArticlesJson(
        '''
        {"articles":[
          {"url":"file:///article","title":"Not a web article","seendate":"20261215T075000Z"}
        ]}
        ''',
        receivedAtUtc: DateTime.utc(2026, 12, 15),
      ),
      throwsFormatException,
    );
  });

  test('parses economic calendar timestamps as UTC and keeps original text values', () {
    final rows = TradingEconomicsCalendarSource.parseCalendarJson(
      '''
      [
        {
          "CalendarID": "87220",
          "Date": "2026-12-16T13:30:00",
          "Country": "United States",
          "Category": "Inflation Rate",
          "Event": "CPI YoY",
          "Actual": "",
          "Previous": "2.4%",
          "Forecast": "2.5%",
          "TEForecast": "2.5%",
          "DateSpan": "1",
          "Importance": 3,
          "LastUpdate": "2026-12-15T08:01:22.125",
          "Revised": "",
          "Currency": "USD",
          "Unit": "%",
          "Source": "Bureau of Labor Statistics",
          "SourceURL": "https://www.bls.gov",
          "URL": "/united-states/inflation-cpi"
        }
      ]
      ''',
      receivedAtUtc: DateTime.utc(2026, 12, 15, 8, 5),
    );

    expect(rows, hasLength(1));
    final event = rows.single;
    expect(event.eventId, 'te_calendar:87220');
    expect(event.scheduledAtUtc, DateTime.utc(2026, 12, 16, 13, 30));
    expect(event.scheduledAtUtc.isUtc, isTrue);
    expect(event.isEstimatedTime, isTrue);
    expect(event.importance, 3);
    expect(event.actual, isNull);
    expect(event.previous, '2.4%');
    expect(event.forecast, '2.5%');
    expect(event.providerForecast, '2.5%');
    expect(
      event.providerLastUpdateAtUtc,
      DateTime.utc(2026, 12, 15, 8, 1, 22, 125),
    );
    expect(event.eventUrl, 'https://tradingeconomics.com/united-states/inflation-cpi');
  });

  test('rejects invalid economic calendar importance and timestamps', () {
    expect(
      () => TradingEconomicsCalendarSource.parseCalendarJson(
        '''
        [{
          "CalendarID":"1",
          "Date":"2026-12-16T13:30:00",
          "Country":"United States",
          "Category":"CPI",
          "Event":"CPI YoY",
          "DateSpan":"0",
          "Importance":4
        }]
        ''',
        receivedAtUtc: DateTime.utc(2026, 12, 15),
      ),
      throwsFormatException,
    );
  });
}
