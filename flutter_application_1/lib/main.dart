// ================= PRICE ALERT IMPORTS =================
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

// ================= ORIGINAL IMPORTS =================
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

// ================= NOTIFICATION SERVICE =================

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> initNotifications() async {
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const settings = InitializationSettings(android: android);
  await notificationsPlugin.initialize(settings);
}

Future<void> showPriceNotification(bool isTelugu) async {
  const android = AndroidNotificationDetails(
    'price_alerts',
    'Price Alerts',
    importance: Importance.max,
    priority: Priority.high,
  );

  const details = NotificationDetails(android: android);

  await notificationsPlugin.show(
    0,
    isTelugu ? "ధర సరిపోలింది" : "Price Matched",
    isTelugu
        ? "మీరు సెట్ చేసిన ధర చేరుకుంది"
        : "Your price condition has been met",
    details,
  );
}

// ================= BACKGROUND WORKER =================

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == "priceCheckTask") {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);

      await notificationsPlugin.initialize(settings);

      final prefs = await SharedPreferences.getInstance();

      final alertsString = prefs.getString('alerts');
      final dataString = prefs.getString('latestPrices');

      if (alertsString == null || dataString == null) {
        return Future.value(true);
      }

      final alerts = jsonDecode(alertsString);
      final jsonData = jsonDecode(dataString);

      bool notificationShown = false;

      for (var alert in alerts) {
        if (notificationShown) break;

        final crop = alert['crop'];
        final max = (alert['max'] ?? 0).toDouble();
        final min = (alert['min'] ?? 0).toDouble();
        final avg = (alert['avg'] ?? 0).toDouble();
        final isTelugu = alert['telugu'] ?? false;

        final markets =
            jsonData.where((e) => e['Commodity Name'] == crop).toList();

        for (var m in markets) {
          final mMax = (m['Maximum'] ?? 0).toDouble();
          final mMin = (m['Minimum'] ?? 0).toDouble();
          final mAvg = (mMax + mMin) / 2;

          bool match = true;

          if (max > 0 && mMax < max) match = false;
          if (min > 0 && mMin < min) match = false;
          if (avg > 0 && mAvg < avg) match = false;

          if (match) {
            await showPriceNotification(isTelugu);
            notificationShown = true;
            break;
          }
        }
      }
    }

    return Future.value(true);
  });
}

// ================= MAIN =================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initNotifications();

  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: true,
  );

  await Workmanager().registerPeriodicTask(
    "priceCheckTaskUnique",
    "priceCheckTask",
    frequency: const Duration(seconds: 15),
  );

  runApp(const InfoCropApp());
}

enum AppLanguage { english, telugu }

// ================= MARKET TRANSLATIONS =================

String translateMarket(String name) {
  const marketMap = {
    "Warangal": "వరంగల్",
    "Khammam": "ఖమ్మం",
    "Nizamabad": "నిజామాబాద్",
    "Karimnagar": "కరీంనగర్",
    "Adilabad": "ఆదిలాబాద్",
    "Mahabubnagar": "మహబూబ్‌నగర్",
    "Nalgonda": "నల్గొండ",
    "Suryapet": "సూర్యాపేట",
    "Siddipet": "సిద్దిపేట",
    "Jagtial": "జగిత్యాల",
    "Miryalaguda": "మిర్యాలగూడ",
    "Bhongir": "భువనగిరి",
    "Zaheerabad": "జహీరాబాద్",
    "Gadwal": "గద్వాల్",
    "Wanaparthy": "వనపర్తి",
    "Kamareddy": "కామారెడ్డి",
    "Kollapu": "కొల్లాపూర్",
    "Mahabubabad": "మహబూబాబాద్",
    "Devarakadra": "దేవరకద్ర",
    "Tirmalagiri": "తిర్మలగిరి",
    "Gajwel": "గజ్వేల్",
    "Enkoor": "ఏంకూర్",
    "Boath": "బోత్హ్",
    "Mahaboobnagar": "మహబూబ్ నగర్",
    "Mahabubmansion": "మహాబుబ్మాన్షన్",
    "Shadnagar": "షాద్నగర్",
    "Meeralamandi": "మీరాలమండి",
    "Madannapeta": "మాదన్నపేట",
    "L.B Nagar": "ఎల్.బి. నగర్",
    "Vantimamidi": "వంటిమామిడి",
  };

  return marketMap[name] ?? name;
}

// ================= WEATHER TRANSLATIONS =================

String translateCondition(String c) {
  const map = {
    "clear sky": "తెరచిన ఆకాశం",
    "few clouds": "కొద్దిగా మేఘాలు",
    "scattered clouds": "చిందరవందర మేఘాలు",
    "broken clouds": "మేఘావృతం",
    "overcast clouds": "పూర్తిగా మేఘావృతం",
    "light rain": "స్వల్ప వర్షం",
    "moderate rain": "మోస్తరు వర్షం",
    "heavy intensity rain": "భారీ వర్షం",
    "very heavy rain": "అతి భారీ వర్షం",
    "extreme rain": "తీవ్ర వర్షం",
  };

  return map[c.toLowerCase()] ?? c;
}

// ================= READABLE TEXT =================

class ReadableText extends StatefulWidget {
  final String text;
  final bool isTelugu;
  final TextStyle? style;
  final FlutterTts? sharedTts;

  const ReadableText({
    Key? key,
    required this.text,
    this.isTelugu = false,
    this.style,
    this.sharedTts,
  }) : super(key: key);

  @override
  State<ReadableText> createState() => _ReadableTextState();
}

class _ReadableTextState extends State<ReadableText> {
  late FlutterTts flutterTts;

  @override
  void initState() {
    super.initState();
    flutterTts = widget.sharedTts ?? FlutterTts();
  }

  Future<void> _speak() async {
    await flutterTts.setLanguage(widget.isTelugu ? "te-IN" : "en-US");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.speak(widget.text);
  }

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Text(widget.text, style: widget.style)),
      IconButton(icon: const Icon(Icons.volume_up), onPressed: _speak)
    ]);
  }
}

// ================= APP ROOT =================

class InfoCropApp extends StatefulWidget {
  const InfoCropApp({super.key});

  @override
  State<InfoCropApp> createState() => _InfoCropAppState();
}

class _InfoCropAppState extends State<InfoCropApp> {
  AppLanguage? _language;
  final FlutterTts _sharedTts = FlutterTts();

  void stopTts() => _sharedTts.stop();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'InfoCrop',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: _language == null
          ? LanguageSelectionScreen(
              onLanguageSelected: (lang) {
                setState(() => _language = lang);
              },
            )
          : CropListScreen(
              language: _language!,
              sharedTts: _sharedTts,
              stopTtsCallback: stopTts,
            ),
    );
  }
}
// ================= LANGUAGE SCREEN =================

class LanguageSelectionScreen extends StatelessWidget {
  final void Function(AppLanguage) onLanguageSelected;

  const LanguageSelectionScreen({super.key, required this.onLanguageSelected});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
              child: Image.asset(
            'assets/images/startup_bg.jpg',
            fit: BoxFit.cover,
          )),
          Container(color: Colors.black.withOpacity(0.35)),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "INFOCROP",
                  style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                    onPressed: () => onLanguageSelected(AppLanguage.english),
                    child: const Text("English")),
                const SizedBox(height: 16),
                ElevatedButton(
                    onPressed: () => onLanguageSelected(AppLanguage.telugu),
                    child: const Text("తెలుగు")),
              ],
            ),
          )
        ],
      ),
    );
  }
}

// ================= CROP LIST =================

class CropListScreen extends StatelessWidget {
  final AppLanguage language;
  final FlutterTts sharedTts;
  final VoidCallback stopTtsCallback;

  CropListScreen(
      {super.key,
      required this.language,
      required this.sharedTts,
      required this.stopTtsCallback});

  final List<Map<dynamic, dynamic>> crops = [
    {
      AppLanguage.english: 'Paddy',
      AppLanguage.telugu: 'వరిపంట',
      'image': 'assets/images/paddy.jpg'
    },
    {
      AppLanguage.english: 'Cotton',
      AppLanguage.telugu: 'పత్తి',
      'image': 'assets/images/cotton.jpg'
    },
    {
      AppLanguage.english: 'Maize',
      AppLanguage.telugu: 'మొక్కజొన్న',
      'image': 'assets/images/maize.jpg'
    },
    {
      AppLanguage.english: 'Red Gram',
      AppLanguage.telugu: 'కందులు',
      'image': 'assets/images/red_gram.jpg'
    },
    {
      AppLanguage.english: 'Green Gram',
      AppLanguage.telugu: 'పెసర్లు',
      'image': 'assets/images/green_gram.jpg'
    },
    {
      AppLanguage.english: 'Ginger',
      AppLanguage.telugu: 'అల్లం',
      'image': 'assets/images/ginger.jpg'
    },
    {
      AppLanguage.english: 'Onion',
      AppLanguage.telugu: 'ఉల్లిపాయ',
      'image': 'assets/images/onion.jpg'
    },
    {
      AppLanguage.english: 'Garlic',
      AppLanguage.telugu: 'వెల్లులి',
      'image': 'assets/images/garlic.jpg'
    },
    {
      AppLanguage.english: 'Green Chillies',
      AppLanguage.telugu: 'పచ్చి మిరప',
      'image': 'assets/images/green_chillies.jpeg'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(language == AppLanguage.english ? "Crops" : "పంటలు")),
      body: Column(
        children: [
          WeatherInfoWidget(isTelugu: language == AppLanguage.telugu),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              padding: const EdgeInsets.all(12),
              children: crops.map((crop) {
                final englishName = crop[AppLanguage.english] as String;
                final teluguName = crop[AppLanguage.telugu] as String;

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => MarketListScreen(
                                  cropName: englishName,
                                  displayName: language == AppLanguage.english
                                      ? englishName
                                      : teluguName,
                                  isTelugu: language == AppLanguage.telugu,
                                  sharedTts: sharedTts,
                                  stopTtsCallback: stopTtsCallback,
                                )));
                  },
                  child: Card(
                    elevation: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                            child:
                                Image.asset(crop['image'], fit: BoxFit.cover)),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: ReadableText(
                            text: language == AppLanguage.english
                                ? englishName
                                : teluguName,
                            isTelugu: language == AppLanguage.telugu,
                            sharedTts: sharedTts,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        )
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          )
        ],
      ),
    );
  }
}

// ================= MARKET LIST =================

class MarketListScreen extends StatefulWidget {
  final String cropName;
  final String displayName;
  final bool isTelugu;
  final FlutterTts sharedTts;
  final VoidCallback stopTtsCallback;

  const MarketListScreen(
      {super.key,
      required this.cropName,
      required this.displayName,
      required this.isTelugu,
      required this.sharedTts,
      required this.stopTtsCallback});

  @override
  State<MarketListScreen> createState() => _MarketListScreenState();
}

class _MarketListScreenState extends State<MarketListScreen> {
  bool loading = true;
  List<dynamic> markets = [];
  List<dynamic> filtered = [];

  final TextEditingController searchController = TextEditingController();

  double avg(Map m) =>
      ((m['Minimum'] ?? 0).toDouble() + (m['Maximum'] ?? 0).toDouble()) / 2;

  @override
  void initState() {
    super.initState();
    loadData();
    searchController.addListener(filterMarkets);
  }

  // ================= PRICE ALERT DIALOG =================

  Future<void> showAlertDialog() async {
    final maxController = TextEditingController();
    final minController = TextEditingController();
    final avgController = TextEditingController();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.isTelugu ? "ధర అలర్ట్" : "Price Alert"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: maxController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: widget.isTelugu ? "గరిష్టం" : "Max"),
            ),
            TextField(
              controller: minController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: widget.isTelugu ? "కనిష్టం" : "Min"),
            ),
            TextField(
              controller: avgController,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: widget.isTelugu ? "సగటు" : "Avg"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();

              final alert = {
                "crop": widget.cropName,
                "max": double.tryParse(maxController.text) ?? 0,
                "min": double.tryParse(minController.text) ?? 0,
                "avg": double.tryParse(avgController.text) ?? 0,
                "telugu": widget.isTelugu
              };

              await prefs.setString('alerts', jsonEncode([alert]));

              Navigator.pop(context);
            },
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  Future<void> speakMarket(Map m) async {
    await widget.sharedTts.setLanguage(widget.isTelugu ? "te-IN" : "en-IN");

    final marketName =
        widget.isTelugu ? translateMarket(m['Market Name']) : m['Market Name'];

    final text = widget.isTelugu
        ? "$marketName మార్కెట్. గరిష్ట ధర ${m['Maximum']} రూపాయలు. కనిష్ట ధర ${m['Minimum']} రూపాయలు."
        : "$marketName market. Maximum ${m['Maximum']} rupees. Minimum ${m['Minimum']} rupees.";

    await widget.sharedTts.speak(text);
  }

  Future<void> loadData() async {
    final jsonString = await rootBundle.loadString('assets/output.json');
    final jsonData = jsonDecode(jsonString);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('latestPrices', jsonEncode(jsonData));

    markets =
        jsonData.where((e) => e['Commodity Name'] == widget.cropName).toList();

    markets.sort((a, b) => avg(b).compareTo(avg(a)));

    filtered = List.from(markets);

    setState(() => loading = false);
  }

  void filterMarkets() {
    final q = searchController.text.toLowerCase();

    filtered = markets
        .where((m) => m['Market Name'].toLowerCase().contains(q))
        .toList();

    filtered.sort((a, b) => avg(b).compareTo(avg(a)));

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final total = filtered.length;

    return Scaffold(
      appBar: AppBar(
        title: ReadableText(
          text: widget.displayName,
          isTelugu: widget.isTelugu,
          sharedTts: widget.sharedTts,
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.notifications), onPressed: showAlertDialog)
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: widget.isTelugu
                          ? "మార్కెట్ వెతకండి"
                          : "Search market",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final m = filtered[i];

                      final average = avg(m);

                      String marketName = widget.isTelugu
                          ? translateMarket(m['Market Name'])
                          : m['Market Name'];

                      Color? cardColor;
                      Color textColor = Colors.black;

                      if (i < 3) {
                        cardColor = Colors.green.shade50;
                        textColor = Colors.green.shade800;
                      } else if (i >= total - 3) {
                        cardColor = Colors.red.shade50;
                        textColor = Colors.red.shade800;
                      }

                      return Card(
                        color: cardColor,
                        child: ListTile(
                          title: Text(marketName,
                              style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            widget.isTelugu
                                ? "గరిష్టం: ₹${m['Maximum']} | కనిష్టం: ₹${m['Minimum']} | సగటు: ₹${average.toStringAsFixed(0)}"
                                : "Max: ₹${m['Maximum']} | Min: ₹${m['Minimum']} | Avg: ₹${average.toStringAsFixed(0)}",
                            style: TextStyle(color: textColor),
                          ),
                          trailing: IconButton(
                              icon: const Icon(Icons.volume_up),
                              onPressed: () => speakMarket(m)),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MarketOptionsScreen(
                                    market: m, isTelugu: widget.isTelugu),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

// ================= MARKET OPTIONS =================

class MarketOptionsScreen extends StatelessWidget {
  final Map market;
  final bool isTelugu;

  const MarketOptionsScreen(
      {super.key, required this.market, required this.isTelugu});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isTelugu ? "ఎంపికలు" : "Options")),
      body: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.location_on),
            title: Text(isTelugu ? "మార్కెట్ వివరాలు" : "Market Details"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      MarketDetailsScreen(market: market, isTelugu: isTelugu),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ================= MARKET DETAILS =================

class MarketDetailsScreen extends StatelessWidget {
  final Map market;
  final bool isTelugu;

  const MarketDetailsScreen(
      {super.key, required this.market, required this.isTelugu});

  void openDirections() async {
    final url = Uri.parse(
        "https://www.google.com/maps/search/?api=1&query=${market['Market Name']}");

    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: Text(isTelugu ? "మార్కెట్ వివరాలు" : "Market Details")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Pincode: ${market['Pincode'] ?? 'N/A'}"),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: openDirections,
              icon: const Icon(Icons.directions),
              label: Text(isTelugu ? "దారులు చూపించు" : "Get Directions"),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= WEATHER =================

class WeatherInfoWidget extends StatefulWidget {
  final bool isTelugu;

  const WeatherInfoWidget({super.key, required this.isTelugu});

  @override
  State<WeatherInfoWidget> createState() => _WeatherInfoWidgetState();
}

class _WeatherInfoWidgetState extends State<WeatherInfoWidget> {
  bool loading = true;
  String city = '';
  double temp = 0;
  String condition = '';

  final FlutterTts tts = FlutterTts();

  static const String weatherApiKey = "e22f97c7f8c1e4c5ce06100c6fe0e228";

  @override
  void initState() {
    super.initState();
    fetchWeather();
  }

  Future<void> speakWeather() async {
    await tts.setLanguage(widget.isTelugu ? "te-IN" : "en-IN");

    final cond = widget.isTelugu ? translateCondition(condition) : condition;

    final text = widget.isTelugu
        ? "స్థానం $city. ఉష్ణోగ్రత $temp డిగ్రీలు. పరిస్థితి $cond"
        : "Location $city. Temperature $temp degrees. Condition $cond";

    await tts.speak(text);
  }

  Future<void> fetchWeather() async {
    try {
      final pos = await Geolocator.getCurrentPosition();

      final url = Uri.parse(
          "https://api.openweathermap.org/data/2.5/weather?lat=${pos.latitude}&lon=${pos.longitude}&units=metric&appid=$weatherApiKey&lang=en");

      final res = await http.get(url);

      final data = jsonDecode(res.body);

      setState(() {
        city = data['name'];
        temp = data['main']['temp'];
        condition = data['weather'][0]['description'];
        loading = false;
      });
    } catch (e) {
      setState(() {
        city =
            widget.isTelugu ? "స్థానం అందుబాటులో లేదు" : "Location unavailable";
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
          padding: EdgeInsets.all(12), child: CircularProgressIndicator());
    }

    final cond = widget.isTelugu ? translateCondition(condition) : condition;

    return Card(
      margin: const EdgeInsets.all(12),
      child: ListTile(
        title: Text(widget.isTelugu ? "స్థానం: $city" : "Location: $city"),
        subtitle: Text(widget.isTelugu
            ? "ఉష్ణోగ్రత: $temp °C | $cond"
            : "Temp: $temp °C | $cond"),
        trailing: IconButton(
            icon: const Icon(Icons.volume_up), onPressed: speakWeather),
      ),
    );
  }
}
