/// Client-side banned word filter (first-pass moderation).
///
/// Covers: profanity, slurs, hate speech, sexual content, harassment,
/// threats, and common leetspeak evasions.
abstract final class WordFilter {
  static const _bannedPatterns = <String>[
    // --- Profanity ---
    'fuck', 'f u c k', 'fck', 'fuk', 'fuq', 'phuck', 'phuk',
    'shit', 'sh1t', 'sh!t', 'bullshit',
    'ass', 'a55', 'asshole', 'arsehole',
    'bitch', 'b1tch', 'b!tch', 'biatch',
    'damn', 'dammit', 'goddamn',
    'dick', 'd1ck', 'dickhead',
    'cock', 'c0ck',
    'cunt', 'c u n t',
    'bastard',
    'piss', 'pissed',
    'crap',
    'wtf', 'stfu', 'gtfo', 'lmfao',

    // --- Racial / ethnic slurs ---
    'nigger', 'n1gger', 'nigg3r', 'nigga', 'n1gga',
    'chink', 'ch1nk',
    'spic', 'sp1c',
    'wetback',
    'gook',
    'kike', 'k1ke',
    'beaner',
    'coon',
    'raghead',
    'towelhead',
    'cracker',
    'gringo',
    'honky',
    'redskin',
    'jap',
    'paki',

    // --- Homophobic / transphobic slurs ---
    'faggot', 'f4ggot', 'fag', 'f4g',
    'dyke', 'dyk3',
    'tranny', 'tr4nny',
    'homo',
    'queer', // context-dependent but filtered for safety
    'sodomite',
    'shemale',

    // --- Ableist slurs ---
    'retard', 'r3tard', 'retarded',
    'spaz', 'spastic',
    'cripple',
    'mongoloid',

    // --- Sexist / gendered slurs ---
    'slut', 'sl0t',
    'whore', 'wh0re',
    'skank',
    'thot',
    'hoe',
    'tramp',
    'bimbo',

    // --- Sexual content ---
    'porn', 'p0rn',
    'hentai',
    'nude', 'nudes',
    'naked',
    'blowjob', 'bj',
    'handjob',
    'cumshot',
    'cum', 'c u m',
    'jizz',
    'orgasm',
    'dildo',
    'vibrator',
    'masturbat',
    'horny', 'h0rny',
    'booty call',
    'hookup',
    'one night stand',
    'friends with benefits',
    'nsfw',
    'xxx',
    'onlyfans',
    'sugar daddy',
    'sugar baby',
    'escort',
    'prostitut',
    'sex worker',
    'erotic',
    'fetish',
    'bondage',
    'kinky',
    'dominatrix',
    'submissive',
    'bdsm',
    'anal',
    'pussy',
    'vagina',
    'penis',
    'tits', 't1ts',
    'boobs', 'b00bs',
    'areola',
    'genitals',
    'circumcis',

    // --- Threats / violence / self-harm ---
    'kill yourself', 'kys', 'k y s',
    'kill you',
    'murder you',
    'die',
    'suicide',
    'self harm', 'self-harm', 'selfharm',
    'cut yourself',
    'hang yourself',
    'shoot you',
    'stab you',
    'rape', 'r4pe',
    'molest',
    'assault',
    'abuse',
    'beat you',
    'strangle',

    // --- Harassment / bullying ---
    'loser',
    'ugly',
    'fat',
    'obese',
    'anorexic',
    'worthless',
    'pathetic',
    'go away',
    'nobody likes you',
    'nobody loves you',
    'waste of space',
    'piece of shit',
    'scum',
    'trash',
    'garbage person',
    'creep',
    'stalker',
    'predator',
    'pervert', 'perv',
    'pedo', 'pedophile', 'paedophile',

    // --- Drugs / illegal activity ---
    'cocaine', 'coke',
    'heroin',
    'meth', 'methamphetamine',
    'crack',
    'ecstasy', 'mdma', 'molly',
    'lsd', 'acid',
    'weed', 'marijuana', 'cannabis',
    'drug dealer',
    'plug', // drug context

    // --- Scam / spam ---
    'venmo me',
    'cashapp me',
    'send money',
    'wire transfer',
    'bitcoin',
    'crypto',
    'nft',
    'investment opportunity',
    'get rich',
    'make money fast',
    'click this link',
    'follow my',
    'check my bio',
    'dm for',

    // --- Misc unwholesome ---
    'suck my',
    'eat my',
    'lick my',
    'smell my',
    'sit on my',
    'bend over',
    'shut up',
    'screw you',
    'eff you',
    'go to hell',
    'bloody hell',
    'prick',
    'wanker',
    'tosser',
    'bellend',
    'twat',
    'douchebag', 'douche',
    'jackass',
    'moron',
    'idiot',
    'imbecile',
    'dumbass',
    'stupid',
  ];

  static final List<RegExp> _compiledPatterns = _bannedPatterns
      .map((word) => RegExp(
            r'\b' + RegExp.escape(word) + r'\b',
            caseSensitive: false,
          ))
      .toList();

  /// Returns true if the text contains banned content.
  static bool containsBannedContent(String text) {
    // Also check with common character substitutions normalized
    final normalized = _normalizeLeetspeak(text);
    return _compiledPatterns
        .any((p) => p.hasMatch(text) || p.hasMatch(normalized));
  }

  /// Returns the text with banned words replaced by asterisks.
  static String censorText(String text) {
    var result = text;
    for (final pattern in _compiledPatterns) {
      result = result.replaceAllMapped(
        pattern,
        (match) => '*' * match.group(0)!.length,
      );
    }
    return result;
  }

  /// Normalize common leetspeak substitutions.
  static String _normalizeLeetspeak(String text) {
    return text
        .replaceAll('0', 'o')
        .replaceAll('1', 'i')
        .replaceAll('3', 'e')
        .replaceAll('4', 'a')
        .replaceAll('5', 's')
        .replaceAll('7', 't')
        .replaceAll('!', 'i')
        .replaceAll('@', 'a')
        .replaceAll('\$', 's');
  }
}
