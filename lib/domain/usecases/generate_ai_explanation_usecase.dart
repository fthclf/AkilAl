import '../entities/decision.dart';
import '../entities/option.dart';
import '../entities/factor.dart';
import '../services/ai_service.dart';
import '../services/scoring_service.dart';
import 'exceptions.dart';

/// Use case for generating AI-powered explanations of decision outcomes.
/// 
/// This use case handles the business logic for requesting AI explanations
/// of why certain options score higher than others, including analysis
/// of factors and scoring logic.
class GenerateAIExplanationUseCase {
  final AIService _aiService;
  final ScoringService _scoringService;

  const GenerateAIExplanationUseCase(this._aiService, this._scoringService);

  /// Generates an AI explanation for a decision's scoring results.
  /// 
  /// [decision] - The complete decision with all options and factors
  /// 
  /// Returns a structured explanation analyzing the factors and scores.
  /// The explanation highlights key factors that drive score differences.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [AIServiceUnavailableException] if the AI service is not available.
  /// Throws [Exception] if the explanation generation fails.
  Future<String> execute(Decision decision) async {
    // Validate input
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Geçersiz karar: $validationError');
    }

    // Check if decision has meaningful content to explain
    if (decision.options.isEmpty) {
      return 'Bu kararın analiz edilecek seçeneği yok. Açıklama almak için faktörlü seçenekler ekleyin.';
    }

    if (decision.options.every((option) => option.factors.isEmpty)) {
      return 'Bu kararın analiz edilecek faktörü yok. Puanlamayı anlamak için seçeneklerinize faktör ekleyin.';
    }

    // Check if AI service is available
    final isAvailable = await _aiService.isAvailable();
    if (!isAvailable) {
      throw AIServiceUnavailableException('AI servisi şu anda kullanılamıyor');
    }

    try {
      // Generate explanation using AI service
      final explanation = await _aiService.explainDecision(decision);
      
      // Enhance explanation with scoring analysis
      return _enhanceExplanation(decision, explanation);
    } catch (e) {
      if (e is ArgumentError || e is AIServiceUnavailableException) {
        rethrow;
      }
      throw Exception('AI açıklaması oluşturulamadı: $e');
    }
  }

  /// Generates a detailed explanation with scoring breakdown.
  /// 
  /// [decision] - The decision to explain
  /// 
  /// Returns a comprehensive explanation including scoring details.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [AIServiceUnavailableException] if the AI service is not available.
  Future<DetailedExplanation> executeDetailed(Decision decision) async {
    final aiExplanation = await execute(decision);
    final scoringAnalysis = _generateScoringAnalysis(decision);
    final recommendations = _generateRecommendations(decision);
    
    return DetailedExplanation(
      aiExplanation: aiExplanation,
      scoringAnalysis: scoringAnalysis,
      recommendations: recommendations,
      decision: decision,
    );
  }

  /// Generates explanation with retry logic for better reliability.
  /// 
  /// [decision] - The decision to explain
  /// [maxRetries] - Maximum number of retry attempts (default: 2)
  /// 
  /// Returns the explanation string.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [AIServiceUnavailableException] if all retry attempts fail.
  Future<String> executeWithRetry({
    required Decision decision,
    int maxRetries = 2,
  }) async {
    if (maxRetries < 0) {
      throw ArgumentError('Max retries must be non-negative');
    }

    Exception? lastException;
    
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await execute(decision);
      } catch (e) {
        lastException = e is Exception ? e : Exception(e.toString());
        
        // Don't retry for validation errors
        if (e is ArgumentError) {
          rethrow;
        }
        
        // If this was the last attempt, rethrow the exception
        if (attempt == maxRetries) {
          break;
        }
        
        // Wait before retrying (exponential backoff)
        await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      }
    }
    
    throw lastException ?? Exception('Failed to generate explanation after $maxRetries retries');
  }

  /// Enhances the AI explanation with additional scoring context.
  /// 
  /// [decision] - The decision being explained
  /// [aiExplanation] - The raw AI explanation
  /// 
  /// Returns the enhanced explanation.
  String _enhanceExplanation(Decision decision, String aiExplanation) {
    final buffer = StringBuffer();
    
    // Add AI explanation
    buffer.writeln(aiExplanation);
    buffer.writeln();
    
    // Add scoring summary
    buffer.writeln('## Puan Özeti');
    final analysis = _scoringService.analyzeScoreDistribution(decision.options);
    buffer.writeln('• En yüksek puan: ${analysis['highest']}');
    buffer.writeln('• En düşük puan: ${analysis['lowest']}');
    buffer.writeln('• Ortalama puan: ${analysis['average']}');
    buffer.writeln('• Puan aralığı: ${analysis['range']}');
    
    // Add tie information if applicable
    if (_scoringService.hasTie(decision.options)) {
      final topOptions = _scoringService.getTopOptions(decision.options);
      buffer.writeln();
      buffer.writeln('**Not:** En yüksek puana sahip ${topOptions.length} seçenek arasında eşitlik var.');
    }
    
    return buffer.toString();
  }

  /// Generates a detailed scoring analysis for the decision.
  /// 
  /// [decision] - The decision to analyze
  /// 
  /// Returns the scoring analysis.
  ScoringAnalysis _generateScoringAnalysis(Decision decision) {
    final optionAnalyses = <OptionAnalysis>[];
    
    for (final option in decision.options) {
      final proFactors = option.proFactors;
      final conFactors = option.conFactors;
      final proScore = proFactors.fold(0, (sum, f) => sum + f.scoreContribution);
      final conScore = conFactors.fold(0, (sum, f) => sum + f.scoreContribution);
      
      optionAnalyses.add(OptionAnalysis(
        option: option,
        totalScore: option.calculatedScore,
        proScore: proScore,
        conScore: conScore,
        proFactorCount: proFactors.length,
        conFactorCount: conFactors.length,
        strongestProFactor: proFactors.isEmpty ? null : 
          proFactors.reduce((a, b) => a.scoreContribution > b.scoreContribution ? a : b),
        strongestConFactor: conFactors.isEmpty ? null :
          conFactors.reduce((a, b) => a.scoreContribution.abs() > b.scoreContribution.abs() ? a : b),
      ));
    }
    
    return ScoringAnalysis(
      optionAnalyses: optionAnalyses,
      distribution: _scoringService.analyzeScoreDistribution(decision.options),
      hasTie: _scoringService.hasTie(decision.options),
      bestOption: decision.options.isEmpty ? null : _scoringService.getBestOption(decision.options),
    );
  }

  /// Generates recommendations based on the decision analysis.
  /// 
  /// [decision] - The decision to analyze
  /// 
  /// Returns a list of recommendations.
  List<String> _generateRecommendations(Decision decision) {
    final recommendations = <String>[];
    
    // Check for options without factors
    final optionsWithoutFactors = decision.options.where((o) => o.factors.isEmpty).toList();
    if (optionsWithoutFactors.isNotEmpty) {
      recommendations.add('Henüz faktörü olmayan ${optionsWithoutFactors.length} seçeneğe faktör eklemeyi düşünün.');
    }
    
    // Check for unbalanced factor distribution
    for (final option in decision.options) {
      if (option.factors.isNotEmpty) {
        final proCount = option.proFactorCount;
        final conCount = option.conFactorCount;
        
        if (proCount == 0) {
          recommendations.add('"${option.title}" seçeneğinin sadece eksi faktörleri var. Artı yönlerini de düşünün.');
        } else if (conCount == 0) {
          recommendations.add('"${option.title}" seçeneğinin sadece artı faktörleri var. Olası dezavantajları da değerlendirin.');
        }
      }
    }
    
    // Check for tie situations
    if (_scoringService.hasTie(decision.options)) {
      recommendations.add('Puanlamada eşitlik var. Eşitliği bozmak için daha fazla faktör eklemeyi veya ağırlıkları ayarlamayı düşünün.');
    }
    
    // Check for very close scores
    final scores = decision.options.map((o) => o.calculatedScore).toList();
    if (scores.length > 1) {
      scores.sort();
      final smallestDifference = scores.last - scores[scores.length - 2];
      if (smallestDifference <= 2 && smallestDifference > 0) {
        recommendations.add('En iyi seçeneklerin puanları çok yakın. Sayıların ötesinde nitel yönleri de değerlendirin.');
      }
    }
    
    return recommendations;
  }
}

/// Detailed explanation result with multiple analysis components.
class DetailedExplanation {
  final String aiExplanation;
  final ScoringAnalysis scoringAnalysis;
  final List<String> recommendations;
  final Decision decision;
  
  const DetailedExplanation({
    required this.aiExplanation,
    required this.scoringAnalysis,
    required this.recommendations,
    required this.decision,
  });
}

/// Analysis of scoring distribution and patterns.
class ScoringAnalysis {
  final List<OptionAnalysis> optionAnalyses;
  final Map<String, int> distribution;
  final bool hasTie;
  final Option? bestOption;
  
  const ScoringAnalysis({
    required this.optionAnalyses,
    required this.distribution,
    required this.hasTie,
    required this.bestOption,
  });
}

/// Analysis of a single option's scoring.
class OptionAnalysis {
  final Option option;
  final int totalScore;
  final int proScore;
  final int conScore;
  final int proFactorCount;
  final int conFactorCount;
  final Factor? strongestProFactor;
  final Factor? strongestConFactor;
  
  const OptionAnalysis({
    required this.option,
    required this.totalScore,
    required this.proScore,
    required this.conScore,
    required this.proFactorCount,
    required this.conFactorCount,
    required this.strongestProFactor,
    required this.strongestConFactor,
  });
}