/// Public emergency and help numbers in Germany (free calls), plus the
/// poison centre for Saxony (GIZ Erfurt). Facts, not advice.
library;

enum HelpLine { emergency, police, doctorOnCall, poison, women, crisis, children }

/// Number as dialled (digits only) and as shown.
const helpNumbers = <HelpLine, ({String dial, String shown})>{
  HelpLine.emergency: (dial: '112', shown: '112'),
  HelpLine.police: (dial: '110', shown: '110'),
  HelpLine.doctorOnCall: (dial: '116117', shown: '116 117'),
  HelpLine.poison: (dial: '0361730730', shown: '0361 730 730'),
  HelpLine.women: (dial: '116016', shown: '116 016'),
  HelpLine.crisis: (dial: '08001110111', shown: '0800 111 0 111'),
  HelpLine.children: (dial: '116111', shown: '116 111'),
};

/// The life-saving ones are shown in red.
bool isUrgentLine(HelpLine l) => l == HelpLine.emergency || l == HelpLine.police;

Uri telUri(HelpLine l) => Uri(scheme: 'tel', path: helpNumbers[l]!.dial);
