# Design Document: AI-Powered Decision Making Assistant

## Overview

The AI-powered Decision Making Assistant is a Flutter mobile application that implements a weighted decision matrix system enhanced with AI-powered insights. The application follows Clean Architecture principles with clear separation of concerns across presentation, domain, and data layers.

The core workflow involves users creating decisions with multiple options, adding weighted factors (pros/cons) to each option, calculating objective scores using a mathematical formula, and receiving AI-generated suggestions and explanations to support their decision-making process.

Key technical components include:
- Flutter frontend with Riverpod state management
- Firebase backend (Auth + Firestore) for data persistence
- OpenRouter API integration for AI capabilities
- fl_chart for data visualization
- Clean Architecture implementation with dependency injection

## Architecture

### Clean Architecture Layers

The application implements Clean Architecture with three distinct layers:

**Presentation Layer:**
- UI widgets and screens
- State management using Riverpod providers
- User input handling and validation
- Chart rendering with fl_chart

**Domain Layer:**
- Business logic and use cases
- Entity models (Decision, Option, Factor)
- Repository interfaces
- Decision scoring algorithm

**Data Layer:**
- Firebase Auth implementation
- Firestore data access
- OpenRouter API client
- Data transfer objects (DTOs)
- Repository implementations

### Dependency Flow

```
Presentation → Domain ← Data
```

The presentation layer depends on domain abstractions, while the data layer implements domain interfaces. This ensures the core business logic remains independent of external frameworks and services.

### State Management Architecture

Riverpod providers are organized by layer:

**Domain Providers:**
- `decisionUseCasesProvider`: Business logic operations
- `scoringServiceProvider`: Decision scoring calculations

**Data Providers:**
- `authRepositoryProvider`: Firebase Auth operations
- `decisionRepositoryProvider`: Firestore data operations
- `aiServiceProvider`: OpenRouter API integration

**Presentation Providers:**
- `decisionListProvider`: UI state for decision list
- `decisionDetailProvider`: UI state for decision details
- `aiSuggestionsProvider`: AI interaction state

## Components and Interfaces

### Core Domain Entities

**Decision Entity:**
```dart
class Decision {
  final String id;
  final String title;
  final String userId;
  final List<Option> options;
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

**Option Entity:**
```dart
class Option {
  final String id;
  final String title;
  final List<Factor> factors;
  final int calculatedScore;
}
```

**Factor Entity:**
```dart
class Factor {
  final String id;
  final String description;
  final int weight; // 1-5
  final int impact; // +1 or -1
}
```

### Repository Interfaces

**Decision Repository:**
```dart
abstract class DecisionRepository {
  Future<List<Decision>> getUserDecisions(String userId);
  Future<Decision> createDecision(Decision decision);
  Future<Decision> updateDecision(Decision decision);
  Future<void> deleteDecision(String decisionId);
  Stream<Decision> watchDecision(String decisionId);
}
```

**AI Service Interface:**
```dart
abstract class AIService {
  Future<List<String>> generateSuggestions(String decisionTitle);
  Future<String> explainDecision(Decision decision);
  Future<List<String>> detectIssues(Decision decision);
}
```

### Use Cases

**Decision Management Use Cases:**
- `CreateDecisionUseCase`: Validates and creates new decisions
- `UpdateDecisionUseCase`: Handles decision modifications
- `DeleteDecisionUseCase`: Removes decisions with validation
- `GetUserDecisionsUseCase`: Retrieves user's decision list

**Scoring Use Cases:**
- `CalculateScoreUseCase`: Implements scoring algorithm
- `CompareOptionsUseCase`: Analyzes option performance
- `GenerateRecommendationUseCase`: Creates textual recommendations

**AI Integration Use Cases:**
- `GenerateAISuggestionsUseCase`: Requests AI factor suggestions
- `GenerateAIExplanationUseCase`: Requests AI decision explanations
- `DetectFactorIssuesUseCase`: Identifies duplicates and contradictions

### UI Components

**Reusable Widgets:**
- `DecisionCard`: Displays decision summary with scores
- `OptionWidget`: Shows option details with factors
- `FactorListItem`: Individual factor display and editing
- `ScoreChart`: fl_chart visualization of decision scores
- `AIInsightCard`: Displays AI-generated content
- `LoadingOverlay`: Consistent loading states
- `ErrorDisplay`: Standardized error presentation

**Screen Components:**
- `DecisionListScreen`: Main dashboard with decision overview
- `DecisionDetailScreen`: Detailed decision editing interface
- `CreateDecisionScreen`: New decision creation flow
- `AIInsightsScreen`: AI suggestions and explanations
- `SettingsScreen`: User preferences and account management

## Data Models

### Firestore Data Structure

**Users Collection:**
```
/users/{userId}
  - email: string
  - displayName: string
  - createdAt: timestamp
  - lastLoginAt: timestamp
```

**Decisions Collection:**
```
/users/{userId}/decisions/{decisionId}
  - title: string
  - createdAt: timestamp
  - updatedAt: timestamp
  - options: array of {
    - id: string
    - title: string
    - factors: array of {
      - id: string
      - description: string
      - weight: number (1-5)
      - impact: number (+1 or -1)
    }
  }
```

### Data Transfer Objects (DTOs)

**DecisionDTO:**
```dart
class DecisionDTO {
  final String? id;
  final String title;
  final String userId;
  final List<OptionDTO> options;
  final Timestamp createdAt;
  final Timestamp updatedAt;
  
  Map<String, dynamic> toFirestore();
  static DecisionDTO fromFirestore(DocumentSnapshot doc);
}
```

### Decision Scoring Algorithm

The core scoring algorithm calculates option scores using:

```
Total Score = Σ(weight × impact) for all factors in an option
```

**Implementation Details:**
- Weight range: 1-5 (importance level)
- Impact values: +1 (pro), -1 (con)
- Score range: Theoretical minimum/maximum depends on factor count
- Tie handling: Multiple options can have identical scores

**Scoring Service:**
```dart
class ScoringService {
  int calculateOptionScore(List<Factor> factors) {
    return factors.fold(0, (sum, factor) => sum + (factor.weight * factor.impact));
  }
  
  Option getBestOption(List<Option> options) {
    return options.reduce((a, b) => a.calculatedScore > b.calculatedScore ? a : b);
  }
  
  bool hasTie(List<Option> options) {
    final maxScore = options.map((o) => o.calculatedScore).reduce(math.max);
    return options.where((o) => o.calculatedScore == maxScore).length > 1;
  }
}
```

### OpenRouter API Integration

**API Configuration:**
- Base URL: `https://openrouter.ai/api/v1/chat/completions`
- Primary Model: `meta-llama/llama-3.3-70b-instruct`
- Fallback Model: `meta-llama/llama-3.1-8b-instruct`
- Authentication: Bearer token from environment variables
- Required Headers: `HTTP-Referer`, `X-Title`

**Request Structure:**
```dart
class OpenRouterRequest {
  final String model;
  final List<ChatMessage> messages;
  final double temperature;
  final int maxTokens;
  
  Map<String, dynamic> toJson();
}
```

**Fallback Mechanism:**
1. Attempt request with Llama 3.3 70B model
2. On failure (timeout, rate limit, error), retry with Llama 3.1 8B
3. On complete failure, return user-friendly error message
4. Log all failures for monitoring and debugging

**AI Prompt Templates:**

*Suggestion Generation:*
```
"Given the decision: '{decisionTitle}', generate 5 relevant pros and 5 relevant cons that someone should consider. Format as a simple list with clear, concise descriptions."
```

*Decision Explanation:*
```
"Analyze this decision matrix and explain why Option A scored {scoreA} while Option B scored {scoreB}. Focus on the key factors that drove the difference. Be objective and logical."
```

*Issue Detection:*
```
"Review these factors and identify any duplicates or contradictions: {factorList}. Provide specific suggestions for resolving any issues found."
```

### Error Handling Strategy

**Network Errors:**
- Implement exponential backoff for API requests
- Cache AI responses locally when possible
- Provide offline mode for core functionality
- Display clear error messages with retry options

**Validation Errors:**
- Client-side validation before API calls
- Server-side validation with detailed error responses
- Field-level error highlighting in UI
- Prevent invalid data submission

**AI Service Errors:**
- Graceful degradation when AI features are unavailable
- Fallback to manual factor entry when suggestions fail
- Clear indication when AI features are offline
- Retry mechanisms with user control

### Security Considerations

**Authentication:**
- Firebase Auth integration with email/password
- Secure token management and refresh
- User session validation on all requests

**Data Privacy:**
- User data isolation in Firestore security rules
- No sharing of decision data between users
- Local data encryption for sensitive information
- Compliance with data protection regulations

**API Security:**
- Environment variable management for API keys
- Request rate limiting and abuse prevention
- Input sanitization for AI prompts
- Secure HTTPS communication only

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Decision Creation and Storage
*For any* valid decision with a non-empty title, creating the decision should result in it being stored in Firestore with a unique identifier and all provided data intact.
**Validates: Requirements 1.1, 1.3**

### Property 2: Empty Input Rejection
*For any* string composed entirely of whitespace or empty content, attempting to use it as a decision title or factor description should be rejected and prevent creation.
**Validates: Requirements 1.2, 3.5**

### Property 3: Decision Retrieval Completeness
*For any* user with previously created decisions, retrieving their decisions should return all decisions they have created with complete data.
**Validates: Requirements 1.4**

### Property 4: Option Management
*For any* decision, adding multiple options should result in each option having a unique identifier and being initialized with an empty factors list.
**Validates: Requirements 2.1, 2.2, 2.3**

### Property 5: Data Persistence Consistency
*For any* change to decisions, options, or factors, the modification should be immediately persisted to Firestore and retrievable in subsequent queries.
**Validates: Requirements 2.4, 3.4**

### Property 6: Factor Validation
*For any* factor creation attempt, the system should only accept factors with non-empty descriptions, weights between 1-5 inclusive, and impacts of exactly +1 or -1.
**Validates: Requirements 3.1, 3.2, 3.3**

### Property 7: Score Calculation Accuracy
*For any* option with factors, the calculated score should equal the sum of (weight × impact) for all factors, and this score should be immediately recalculated when factors change.
**Validates: Requirements 4.1, 4.2, 4.3**

### Property 8: Recommendation Generation
*For any* set of options with calculated scores, the system should correctly identify and recommend the highest-scoring option, or indicate a tie when multiple options share the highest score.
**Validates: Requirements 5.2, 5.3**

### Property 9: Visualization Completeness
*For any* decision with options, the system should display both individual factor contributions and total scores using fl_chart visualizations.
**Validates: Requirements 5.1, 5.4**

### Property 10: AI Suggestion Integration
*For any* AI-generated suggestions, users should be able to convert them into factors with proper validation and persistence.
**Validates: Requirements 6.3**

### Property 11: AI Service Interface Compliance
*For any* AI service interaction, the system should only use text input and produce text output, maintaining the specified interface constraints.
**Validates: Requirements 6.2, 6.4**

### Property 12: AI Analysis Completeness
*For any* decision analysis request, the AI service should process all factors and scores from all options in the decision.
**Validates: Requirements 7.1**

### Property 13: AI Output Structure
*For any* AI-generated explanation or analysis, the output should follow a structured format appropriate for the request type.
**Validates: Requirements 7.3**

### Property 14: AI Issue Detection
*For any* decision with duplicate or contradictory factors, the AI service should identify these issues and provide actionable suggestions for resolution.
**Validates: Requirements 8.1, 8.2, 8.3**

### Property 15: API Request Formatting
*For any* AI service request, the system should use the correct OpenRouter endpoint with proper authentication headers (Authorization Bearer, HTTP-Referer, X-Title).
**Validates: Requirements 9.1, 9.2, 9.3**

### Property 16: AI Service Fallback
*For any* AI request where the primary model (Llama 3.3 70B) fails, the system should automatically attempt the fallback model (Llama 3.1 8B) before reporting errors.
**Validates: Requirements 9.4, 9.5**

### Property 17: User Authentication and Data Isolation
*For any* user, the system should require Firebase authentication for access and ensure complete data isolation between different users.
**Validates: Requirements 10.1, 10.2, 10.4**

### Property 18: Login Data Retrieval
*For any* authenticated user, logging in should retrieve all their previously created decisions with complete data integrity.
**Validates: Requirements 10.3**

### Property 19: Offline Data Management
*For any* offline scenario, the system should cache data locally and synchronize changes when connectivity is restored.
**Validates: Requirements 10.5**

### Property 20: Error Handling and User Feedback
*For any* error condition (network, validation, AI service), the system should provide appropriate user feedback including loading indicators, error messages, and field highlighting as applicable.
**Validates: Requirements 12.1, 12.2, 12.3, 12.4, 12.5**

## Error Handling

### Network Error Management
- **Connection Failures**: Implement exponential backoff with maximum retry limits
- **Timeout Handling**: Set appropriate timeouts for different operation types
- **Offline Mode**: Cache critical data locally and provide offline functionality
- **Sync Recovery**: Automatically sync cached changes when connectivity returns

### AI Service Error Handling
- **Primary Model Failures**: Automatic fallback to secondary model
- **Complete Service Failures**: Graceful degradation with manual alternatives
- **Rate Limiting**: Respect API limits with appropriate backoff strategies
- **Invalid Responses**: Validate AI responses and handle malformed data

### Data Validation Errors
- **Client-Side Validation**: Immediate feedback for invalid inputs
- **Server-Side Validation**: Secondary validation with detailed error responses
- **Field-Level Errors**: Specific highlighting of problematic fields
- **Batch Validation**: Efficient validation of multiple fields simultaneously

### Authentication Errors
- **Token Expiration**: Automatic token refresh with fallback to re-authentication
- **Permission Denied**: Clear messaging and appropriate user guidance
- **Account Issues**: Proper handling of suspended or deleted accounts
- **Session Management**: Secure session handling with automatic cleanup

## Testing Strategy

### Dual Testing Approach

The application requires both unit testing and property-based testing for comprehensive coverage:

**Unit Tests:**
- Specific examples demonstrating correct behavior
- Edge cases and boundary conditions
- Integration points between components
- Error conditions and exception handling
- UI component behavior and state management

**Property-Based Tests:**
- Universal properties that hold for all valid inputs
- Comprehensive input coverage through randomization
- Business logic validation across diverse scenarios
- Data integrity and consistency verification
- API contract compliance testing

### Property-Based Testing Configuration

**Framework Selection:**
- Use `test` package with custom property testing utilities for Dart/Flutter
- Implement generators for Decision, Option, and Factor entities
- Configure minimum 100 iterations per property test
- Use seed-based randomization for reproducible test failures

**Test Organization:**
Each correctness property must be implemented as a single property-based test with the following tag format:
```dart
// Feature: ai-decision-assistant, Property 1: Decision Creation and Storage
```

**Generator Strategy:**
- **DecisionGenerator**: Creates valid decisions with random titles and option counts
- **OptionGenerator**: Generates options with varying factor combinations
- **FactorGenerator**: Produces factors with valid weights (1-5) and impacts (±1)
- **InvalidInputGenerator**: Creates edge cases for validation testing
- **ScoreScenarioGenerator**: Generates specific scoring scenarios for testing

### Unit Testing Focus Areas

**Core Algorithm Testing:**
- Decision scoring calculations with known factor combinations
- Tie detection with identical scores
- Recommendation generation logic
- Edge cases like empty options or extreme scores

**Integration Testing:**
- Firebase Auth integration with mock authentication
- Firestore operations with test database
- AI service integration with mock responses
- State management with Riverpod providers

**UI Component Testing:**
- Widget rendering with various data states
- User interaction handling and validation
- Error state display and recovery
- Loading state management and transitions

**Error Scenario Testing:**
- Network failure simulation and recovery
- AI service failure and fallback behavior
- Invalid input handling and user feedback
- Authentication failure and re-authentication flows

### Test Data Management

**Mock Data Strategy:**
- Predefined decision scenarios for consistent testing
- Generated test data for property-based tests
- Mock AI responses for predictable testing
- Test user accounts with known data sets

**Test Environment Setup:**
- Firebase emulator for local testing
- Mock OpenRouter API responses
- Isolated test databases
- Automated test data cleanup

### Performance Testing Considerations

**Load Testing:**
- Decision creation and retrieval performance
- Large factor list handling
- Concurrent user simulation
- Memory usage monitoring

**UI Performance:**
- Chart rendering with large datasets
- List scrolling with many decisions
- State update performance
- Animation smoothness testing