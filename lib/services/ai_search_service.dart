import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';

class AISearchService {
  List<dynamic>? _medicineData;
  bool _isReady = false;

  final Set<String> _stopWords = {
    'tablet', 'tablets', 'capsule', 'capsules', 'injection', 'syrup',
    'ip', 'bp', 'usp', 'mg', 'ml', 'g', 'gram', 'unit', 'release', 
    'oral', 'suspension', 'solution', 'gel', 'cream', 'ointment', 
    'eye', 'ear', 'drops', 'dispersible', 'coated', 'prolonged', 'sustained',
    'contains', 'dosage', 'store', 'india', 'ltd', 'pvt', 'mfg', 'marketed'
  };

  Future<void> initialize() async {
    try {
      final jsonString = await rootBundle.loadString('assets/med_voice_final_dataset.json');
      _medicineData = json.decode(jsonString);
      _isReady = true;
      print("✅ Database Loaded: ${_medicineData!.length} medicines");
    } catch (e) {
      print("❌ Error loading database: $e");
    }
  }

  // --- NEW: Get suggestions for Doctor's Autocomplete ---
  List<Map<String, dynamic>> getSuggestions(String query) {
    if (!_isReady || query.isEmpty) return [];
    
    String cleanQuery = query.toLowerCase();
    
    return _medicineData!
        .where((med) => med['name'].toString().toLowerCase().contains(cleanQuery))
        .take(5) // Limit to 5 suggestions
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  // --- FEATURE: Find Similar Medicines ---
  List<Map<String, dynamic>> findSimilarMedicines(Map<String, dynamic> sourceMed) {
    if (!_isReady) return [];
    
    // Get the source "Used For" list
    List<String> sourceTreats = (sourceMed['treats'] as List)
        .map((e) => e.toString().toLowerCase())
        .toList();
    
    List<Map<String, dynamic>> candidates = [];

    for (var med in _medicineData!) {
      // Skip the medicine itself
      if (med['name'] == sourceMed['name']) continue;

      List<String> targetTreats = (med['treats'] as List)
          .map((e) => e.toString().toLowerCase())
          .toList();
      
      // Calculate Overlap: How many "uses" match?
      int overlap = 0;
      for (var t in sourceTreats) {
        if (targetTreats.contains(t)) overlap++;
      }

      // Bonus: If Generic name matches, give huge points (Direct Substitute)
      if (med['generic'] == sourceMed['generic']) {
        overlap += 5; 
      }

      if (overlap > 0) {
        var candidate = Map<String, dynamic>.from(med);
        candidate['similarity_score'] = overlap;
        candidates.add(candidate);
      }
    }

    // Sort by most similar first
    candidates.sort((a, b) => b['similarity_score'].compareTo(a['similarity_score']));

    // Return Top 10
    return candidates.take(10).toList();
  }

  // --- EXISTING PREDICTION LOGIC ---
  Future<Map<String, dynamic>?> predictMedicine(String ocrText) async {
    if (!_isReady || ocrText.isEmpty) return null;

    List<String> ocrTokens = _cleanAndTokenize(ocrText);
    if (ocrTokens.isEmpty) return null;

    // Strategy 1: Generic Match
    List<Map<String, dynamic>> genericCandidates = [];
    for (var med in _medicineData!) {
      double score = _calculateSimilarity(med['generic'], ocrTokens);
      if (score > 0.6) genericCandidates.add(med);
    }

    if (genericCandidates.isEmpty) return _searchByBrandName(ocrTokens);
    if (genericCandidates.length == 1) return genericCandidates[0];

    // Strategy 2: Tie Breaker
    Map<String, dynamic>? bestMatch;
    double highestBrandScore = -1.0;

    for (var candidate in genericCandidates) {
      double brandScore = _calculateSimilarity(candidate['name'], ocrTokens);
      if (brandScore > highestBrandScore) {
        highestBrandScore = brandScore;
        bestMatch = candidate;
      }
    }
    return bestMatch ?? genericCandidates[0];
  }

  Map<String, dynamic>? _searchByBrandName(List<String> ocrTokens) {
    Map<String, dynamic>? bestMatch;
    double highestScore = 0.0;
    for (var med in _medicineData!) {
      double score = _calculateSimilarity(med['name'], ocrTokens);
      if (score > highestScore) {
        highestScore = score;
        bestMatch = med;
      }
    }
    return highestScore > 0.5 ? bestMatch : null;
  }

  List<String> _cleanAndTokenize(String text) {
    return text.toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 2)
        .where((word) => !_stopWords.contains(word))
        .toList();
  }

  double _calculateSimilarity(String dbText, List<String> ocrTokens) {
    List<String> dbTokens = _cleanAndTokenize(dbText);
    if (dbTokens.isEmpty || ocrTokens.isEmpty) return 0.0;
    int matches = 0;
    for (String ocrWord in ocrTokens) {
      for (String dbWord in dbTokens) {
        if (_levenshteinSimilarity(ocrWord, dbWord) > 0.85) {
          matches++;
          break; 
        }
      }
    }
    return matches / max(dbTokens.length, 1);
  }

  double _levenshteinSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    List<List<int>> d = List.generate(s1.length + 1, (i) => List.filled(s2.length + 1, 0));
    for (int i = 0; i <= s1.length; i++) d[i][0] = i;
    for (int j = 0; j <= s2.length; j++) d[0][j] = j;
    for (int i = 1; i <= s1.length; i++) {
      for (int j = 1; j <= s2.length; j++) {
        int cost = (s1[i - 1] == s2[j - 1]) ? 0 : 1;
        d[i][j] = [d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost].reduce(min);
      }
    }
    return 1.0 - (d[s1.length][s2.length] / max(s1.length, s2.length));
  }
}