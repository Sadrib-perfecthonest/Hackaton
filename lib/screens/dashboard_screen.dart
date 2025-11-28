import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class DashboardScreen extends StatefulWidget {
  final bool isBangla;
  final Map<String, dynamic> batchData;
  DashboardScreen({required this.isBangla, required this.batchData});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? weather;
  List<dynamic> forecast = [];
  String advisory = "";
  String riskSummary = "";
  int etclHours = 0;
  final String weatherApiKey = "efd7529b3243b1f612734dc3664e89e4";
  bool _isLoading = true;
  String _apiStatus = "";

  @override
  void initState() {
    super.initState();
    fetchWeather();
  }

  Future<void> fetchWeather() async {
    try {
      double lat = 23.8103;
      double lon = 90.4125;

      final url =
          "https://api.openweathermap.org/data/2.5/forecast?lat=$lat&lon=$lon&appid=$weatherApiKey&units=metric";

      setState(() {
        _apiStatus = widget.isBangla ? "API কল করা হচ্ছে..." : "Calling API...";
      });

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          weather = data["list"][0];
          forecast = data["list"].take(5).toList();
          _isLoading = false;
          _apiStatus = widget.isBangla ? "ডেটা লোড হয়েছে" : "Data loaded";
        });
        generateAdvisoryAndPrediction();
      } else {
        final errorData = jsonDecode(response.body);
        setState(() {
          _apiStatus =
              widget.isBangla
                  ? "API ত্রুটি: ${errorData['message']}"
                  : "API Error: ${errorData['message']}";
        });
        generateMockWeatherData();
      }
    } catch (e) {
      setState(() {
        _apiStatus =
            widget.isBangla ? "নেটওয়ার্ক ত্রুটি: $e" : "Network Error: $e";
      });
      generateMockWeatherData();
    }
  }

  void generateMockWeatherData() {
    setState(() {
      weather = {
        "main": {"temp": 28.5, "humidity": 75},
        "pop": 0.3,
        "weather": [
          {"description": widget.isBangla ? "হালকা মেঘ" : "light clouds"},
        ],
      };

      forecast = List.generate(5, (index) {
        return {
          "main": {"temp": 28 + (index * 0.8), "humidity": 70 + (index * 2)},
          "pop": (index % 2 == 0) ? 0.6 : 0.2,
          "weather": [
            {"description": widget.isBangla ? "হালকা মেঘ" : "light clouds"},
          ],
          "dt_txt": "2025-01-${15 + index} 12:00:00",
        };
      });
      _isLoading = false;
      generateAdvisoryAndPrediction();
    });
  }

  void generateAdvisoryAndPrediction() {
    if (forecast.isEmpty) return;

    String crop = widget.batchData["crop"] ?? "";
    String storage = widget.batchData["storage"] ?? "";

    double avgTemp = 0;
    double avgHumidity = 0;
    double maxRain = 0;

    for (var day in forecast.take(3)) {
      avgTemp += (day["main"]["temp"] ?? 0).toDouble();
      avgHumidity += (day["main"]["humidity"] ?? 0).toDouble();
      double rain = ((day["pop"] ?? 0) * 100);
      if (rain > maxRain) maxRain = rain;
    }

    avgTemp = avgTemp / 3;
    avgHumidity = avgHumidity / 3;

    generateAdvisory(crop, storage, avgTemp, avgHumidity, maxRain);
    generateETCLPrediction(avgTemp, avgHumidity, maxRain);
  }

  void generateAdvisory(
    String crop,
    String storage,
    double temp,
    double humidity,
    double rain,
  ) {
    if (widget.isBangla) {
      if (rain > 80) {
        advisory =
            "আগামী ৩ দিনে বৃষ্টি ${rain.toStringAsFixed(0)}% → আপনার $crop আজই কাটুন অথবা ভালো করে ঢেকে রাখুন";
      } else if (rain > 60) {
        advisory =
            "বৃষ্টি সম্ভাবনা ${rain.toStringAsFixed(0)}% → $crop শুকানোর সময় পাচ্ছেন না, দ্রুত সংরক্ষণ করুন";
      } else if (temp > 35) {
        advisory =
            "তাপমাত্রা ${temp.toStringAsFixed(0)}°C → $crop অতিরিক্ত গরমে নষ্ট হতে পারে, বাতাস চলাচল বাড়ান";
      } else if (humidity > 85) {
        advisory =
            "আর্দ্রতা ${humidity.toStringAsFixed(0)}% → $crop এ ছত্রাক লাগার সম্ভাবনা, শুকানোর ব্যবস্থা করুন";
      } else if (temp < 15) {
        advisory =
            "তাপমাত্রা ${temp.toStringAsFixed(0)}°C → $crop ঠান্ডায় ক্ষতি হতে পারে, গরম কাপড় দিয়ে ঢেকে রাখুন";
      } else {
        advisory =
            "আবহাওয়া স্বাভাবিক। $crop এর নিয়মিত যত্ন নিন এবং পর্যবেক্ষণ করুন";
      }
    } else {
      if (rain > 80) {
        advisory =
            "Rain ${rain.toStringAsFixed(0)}% in next 3 days → Harvest your $crop today or cover properly";
      } else if (rain > 60) {
        advisory =
            "Rain probability ${rain.toStringAsFixed(0)}% → No drying time for $crop, store quickly";
      } else if (temp > 35) {
        advisory =
            "Temperature ${temp.toStringAsFixed(0)}°C → $crop may spoil in heat, increase ventilation";
      } else if (humidity > 85) {
        advisory =
            "Humidity ${humidity.toStringAsFixed(0)}% → Fungal risk for $crop, arrange drying";
      } else if (temp < 15) {
        advisory =
            "Temperature ${temp.toStringAsFixed(0)}°C → $crop may damage in cold, cover with warm cloth";
      } else {
        advisory = "Weather normal. Take regular care and monitor your $crop";
      }
    }
  }

  void generateETCLPrediction(double temp, double humidity, double rain) {
    etclHours = 168;

    if (temp > 35)
      etclHours -= 40;
    else if (temp > 30)
      etclHours -= 20;

    if (humidity > 85)
      etclHours -= 35;
    else if (humidity > 75)
      etclHours -= 20;

    if (rain > 80)
      etclHours -= 30;
    else if (rain > 60)
      etclHours -= 15;

    if (etclHours < 24) etclHours = 24;
    if (etclHours > 168) etclHours = 168;

    if (widget.isBangla) {
      if (etclHours <= 48) {
        riskSummary =
            "খুব বেশি ঝুঁকি! ফসল নষ্ট হতে পারে মাত্র $etclHours ঘন্টার মধ্যে। এখনই ব্যবস্থা নিন";
      } else if (etclHours <= 72) {
        riskSummary =
            "বেশি ঝুঁকি। ফসল নষ্ট হতে পারে $etclHours ঘন্টার মধ্যে। সতর্ক থাকুন";
      } else if (etclHours <= 120) {
        riskSummary =
            "মাঝারি ঝুঁকি। ফসল নিরাপদ থাকবে $etclHours ঘন্টা। নিয়মিত দেখভাল করুন";
      } else {
        riskSummary =
            "কম ঝুঁকি। ফসল নিরাপদ থাকবে $etclHours ঘন্টা পর্যন্ত। স্বাভাবিক যত্ন নিন";
      }
    } else {
      if (etclHours <= 48) {
        riskSummary =
            "Very high risk! Crop may spoil within $etclHours hours. Take action now";
      } else if (etclHours <= 72) {
        riskSummary =
            "High risk. Crop may spoil within $etclHours hours. Stay alert";
      } else if (etclHours <= 120) {
        riskSummary =
            "Medium risk. Crop safe for $etclHours hours. Monitor regularly";
      } else {
        riskSummary =
            "Low risk. Crop safe for $etclHours hours. Normal care needed";
      }
    }
  }

  IconData _getWeatherIcon(double temp, double rainChance) {
    if (rainChance > 70) return Icons.beach_access;
    if (temp > 35) return Icons.wb_sunny;
    if (temp < 20) return Icons.ac_unit;
    return Icons.cloud;
  }

  Color _getRiskColor() {
    if (etclHours <= 48) return Colors.red;
    if (etclHours <= 72) return Colors.orange;
    if (etclHours <= 120) return Colors.yellow.shade700;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final crop = widget.batchData["crop"] ?? "";
    final weight = widget.batchData["weight"] ?? "";
    final date = widget.batchData["date"] ?? "";
    final location = widget.batchData["location"] ?? "";
    final storage = widget.batchData["storage"] ?? "";

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isBangla ? "ফসল ড্যাশবোর্ড" : "Crop Dashboard"),
        backgroundColor: Colors.green,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
                _apiStatus = "";
              });
              fetchWeather();
            },
          ),
        ],
      ),
      body:
          _isLoading
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                    ),
                    SizedBox(height: 16),
                    Text(
                      widget.isBangla ? "লোড হচ্ছে..." : "Loading...",
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    if (_apiStatus.isNotEmpty) ...[
                      SizedBox(height: 8),
                      Text(
                        _apiStatus,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              )
              : SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_apiStatus.contains("Error") ||
                        _apiStatus.contains("ত্রুটি"))
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(12),
                        margin: EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          border: Border.all(color: Colors.orange.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning, color: Colors.orange.shade700),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _apiStatus,
                                style: TextStyle(
                                  color: Colors.orange.shade800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.agriculture,
                                  color: Colors.green,
                                  size: 24,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  widget.isBangla
                                      ? "ব্যাচের তথ্য"
                                      : "Batch Information",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16),
                            _buildInfoRow(
                              Icons.grass,
                              widget.isBangla ? "ফসল" : "Crop",
                              crop,
                            ),
                            _buildInfoRow(
                              Icons.scale,
                              widget.isBangla ? "ওজন" : "Weight",
                              "$weight kg",
                            ),
                            _buildInfoRow(
                              Icons.calendar_today,
                              widget.isBangla ? "তারিখ" : "Date",
                              date,
                            ),
                            _buildInfoRow(
                              Icons.location_on,
                              widget.isBangla ? "অবস্থান" : "Location",
                              location,
                            ),
                            _buildInfoRow(
                              Icons.storage,
                              widget.isBangla
                                  ? "সংরক্ষণ পদ্ধতি"
                                  : "Storage Method",
                              storage,
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 24),

                    Text(
                      widget.isBangla
                          ? "আবহাওয়া পূর্বাভাস (৫ দিন)"
                          : "Weather Forecast (5 Days)",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    ),
                    SizedBox(height: 12),

                    ...forecast.asMap().entries.map((entry) {
                      final index = entry.key;
                      final f = entry.value;
                      final temp = (f["main"]["temp"] ?? 0).toDouble();
                      final humidity = f["main"]["humidity"] ?? 0;
                      final rain = ((f["pop"] ?? 0) * 100);
                      final description =
                          f["weather"][0]["description"] ??
                          (widget.isBangla ? "হালকা মেঘ" : "light clouds");

                      return Card(
                        elevation: 2,
                        margin: EdgeInsets.symmetric(vertical: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _getWeatherIcon(temp, rain),
                              color: Colors.green.shade700,
                              size: 24,
                            ),
                          ),
                          title: Text(
                            "${temp.toStringAsFixed(0)}°C",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                description.toString(),
                                style: TextStyle(fontSize: 14),
                              ),
                              SizedBox(height: 4),
                              Text(
                                widget.isBangla
                                    ? "আর্দ্রতা: $humidity% • বৃষ্টি: ${rain.toStringAsFixed(0)}%"
                                    : "Humidity: $humidity% • Rain: ${rain.toStringAsFixed(0)}%",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          trailing: Text(
                            "Day ${index + 1}",
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),

                    SizedBox(height: 24),

                    Card(
                      elevation: 4,
                      color: Colors.yellow.shade50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: Colors.yellow.shade300,
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.lightbulb_outline,
                                  color: Colors.orange.shade700,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  widget.isBangla ? "পরামর্শ" : "Advisory",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange.shade800,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Text(
                              advisory,
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.4,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 20),

                    Card(
                      elevation: 4,
                      color: _getRiskColor().withOpacity(0.1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: _getRiskColor(), width: 1),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.warning, color: _getRiskColor()),
                                SizedBox(width: 8),
                                Text(
                                  widget.isBangla
                                      ? "ঝুঁকি পূর্বাভাস"
                                      : "Risk Forecast",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: _getRiskColor(),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Text(
                              riskSummary,
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.4,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            SizedBox(height: 16),
                            LinearProgressIndicator(
                              value: (168 - etclHours) / 168,
                              backgroundColor: Colors.grey.shade300,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getRiskColor(),
                              ),
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  widget.isBangla ? "ঝুঁকি কম" : "Low Risk",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                Text(
                                  widget.isBangla ? "ঝুঁকি বেশি" : "High Risk",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_apiStatus.contains("Error") ||
                        _apiStatus.contains("ত্রুটি"))
                      Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.orange,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.isBangla
                                    ? "দ্রষ্টব্য: API সমস্যার কারণে ডেমো ডেটা দেখানো হচ্ছে"
                                    : "Note: Showing demo data due to API issues",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange.shade700,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              "$label:",
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(value, style: TextStyle(color: Colors.grey.shade800)),
          ),
        ],
      ),
    );
  }
}
