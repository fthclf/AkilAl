# Requirements Document

## Introduction

The AI-powered Decision Making Assistant is a mobile application that helps users make rational decisions using weighted decision matrices combined with AI-based explanations and suggestions. The system enables users to create decisions with multiple options, evaluate factors with weights and impacts, calculate objective scores, and receive AI-powered insights to support their decision-making process.

## Glossary

- **Decision_Assistant**: The mobile application system
- **Decision**: A choice scenario created by a user with a title and multiple options
- **Option**: A possible choice within a decision (e.g., "Option A", "Option B")
- **Factor**: A consideration for an option with description, weight, and impact
- **Weight**: An integer value from 1-5 indicating the importance of a factor
- **Impact**: A value of +1 (pro) or -1 (con) indicating whether a factor is positive or negative
- **Decision_Score**: Calculated value using formula: sum(weight * impact) for all factors in an option
- **AI_Service**: The OpenRouter API integration for generating suggestions and explanations
- **User**: A person using the application to make decisions
- **Firestore**: The Firebase database storing user data and decisions

## Requirements

### Requirement 1: Decision Management

**User Story:** As a user, I want to create and manage decisions with titles, so that I can organize my decision-making process.

#### Acceptance Criteria

1. WHEN a user creates a new decision, THE Decision_Assistant SHALL store it with a unique identifier and title
2. WHEN a user provides a decision title, THE Decision_Assistant SHALL validate it is not empty
3. THE Decision_Assistant SHALL persist all decisions to Firestore immediately upon creation
4. WHEN a user views their decisions, THE Decision_Assistant SHALL display all previously created decisions

### Requirement 2: Option Management

**User Story:** As a user, I want to add multiple options to each decision, so that I can compare different choices.

#### Acceptance Criteria

1. WHEN a user adds an option to a decision, THE Decision_Assistant SHALL create the option with a unique identifier
2. THE Decision_Assistant SHALL allow multiple options per decision
3. WHEN an option is created, THE Decision_Assistant SHALL initialize it with an empty factors list
4. THE Decision_Assistant SHALL persist option changes to Firestore immediately

### Requirement 3: Factor Management

**User Story:** As a user, I want to add factors to each option with descriptions, weights, and impacts, so that I can systematically evaluate my choices.

#### Acceptance Criteria

1. WHEN a user adds a factor to an option, THE Decision_Assistant SHALL require a description, weight (1-5), and impact (+1 or -1)
2. WHEN a user provides a factor weight, THE Decision_Assistant SHALL validate it is between 1 and 5 inclusive
3. WHEN a user provides a factor impact, THE Decision_Assistant SHALL validate it is either +1 or -1
4. THE Decision_Assistant SHALL persist factor changes to Firestore immediately
5. WHEN a factor description is empty, THE Decision_Assistant SHALL prevent factor creation

### Requirement 4: Decision Score Calculation

**User Story:** As a user, I want the system to calculate objective scores for each option, so that I can see which option performs better mathematically.

#### Acceptance Criteria

1. WHEN calculating an option score, THE Decision_Assistant SHALL use the formula: sum(weight * impact) for all factors
2. WHEN factors are added or modified, THE Decision_Assistant SHALL recalculate scores immediately
3. THE Decision_Assistant SHALL display the calculated score for each option
4. WHEN an option has no factors, THE Decision_Assistant SHALL display a score of zero

### Requirement 5: Results Visualization

**User Story:** As a user, I want to see decision results through charts and clear recommendations, so that I can easily understand which option is better.

#### Acceptance Criteria

1. WHEN displaying results, THE Decision_Assistant SHALL show scores using fl_chart visualizations
2. THE Decision_Assistant SHALL provide a clear textual recommendation indicating the highest-scoring option
3. WHEN multiple options have the same score, THE Decision_Assistant SHALL indicate a tie
4. THE Decision_Assistant SHALL display both individual factor contributions and total scores

### Requirement 6: AI-Powered Suggestions

**User Story:** As a user, I want AI to suggest pros and cons based on my decision title, so that I can discover factors I might not have considered.

#### Acceptance Criteria

1. WHEN a user requests AI suggestions, THE AI_Service SHALL generate relevant pros and cons based on the decision title
2. THE AI_Service SHALL provide structured suggestions with clear descriptions
3. WHEN AI suggestions are generated, THE Decision_Assistant SHALL allow users to add them as factors
4. THE AI_Service SHALL use only text input and provide only text output

### Requirement 7: AI-Powered Explanations

**User Story:** As a user, I want AI to explain why one option scores higher than another, so that I can understand the reasoning behind the mathematical results.

#### Acceptance Criteria

1. WHEN generating explanations, THE AI_Service SHALL analyze the factors and scores of all options
2. THE AI_Service SHALL provide logical reasoning for why one option outperforms others
3. THE AI_Service SHALL keep explanations objective and structured
4. WHEN options have similar scores, THE AI_Service SHALL explain the close comparison

### Requirement 8: AI Quality Assurance

**User Story:** As a user, I want AI to detect duplicated or contradictory factors, so that my decision analysis remains accurate and consistent.

#### Acceptance Criteria

1. WHEN analyzing factors, THE AI_Service SHALL identify potential duplicates across all options
2. WHEN analyzing factors, THE AI_Service SHALL detect contradictory factors within the same option
3. THE AI_Service SHALL provide suggestions for resolving detected issues
4. THE Decision_Assistant SHALL display AI-detected issues to the user for review

### Requirement 9: OpenRouter API Integration

**User Story:** As a system administrator, I want reliable AI service integration with proper fallback mechanisms, so that the application remains functional even when the primary AI model is unavailable.

#### Acceptance Criteria

1. WHEN making AI requests, THE AI_Service SHALL use POST https://openrouter.ai/api/v1/chat/completions
2. THE AI_Service SHALL include Authorization Bearer token from environment variables
3. THE AI_Service SHALL always include HTTP-Referer and X-Title headers in requests
4. WHEN the primary model (meta-llama/llama-3.3-70b-instruct) fails, THE AI_Service SHALL fallback to meta-llama/llama-3.1-8b-instruct
5. WHEN both models fail, THE AI_Service SHALL return appropriate error messages to the user

### Requirement 10: Data Persistence and Authentication

**User Story:** As a user, I want my decisions to be securely stored and accessible across sessions, so that I can continue working on decisions over time.

#### Acceptance Criteria

1. THE Decision_Assistant SHALL authenticate users through Firebase Auth
2. THE Decision_Assistant SHALL store all user data in Firestore with proper user isolation
3. WHEN a user logs in, THE Decision_Assistant SHALL retrieve their previously created decisions
4. THE Decision_Assistant SHALL ensure data privacy by restricting access to authenticated users only
5. WHEN offline, THE Decision_Assistant SHALL cache data locally and sync when connection is restored

### Requirement 11: Clean Architecture Implementation

**User Story:** As a developer, I want the application to follow Clean Architecture principles, so that the codebase is maintainable, testable, and scalable.

#### Acceptance Criteria

1. THE Decision_Assistant SHALL implement clear separation between presentation, domain, and data layers
2. THE Decision_Assistant SHALL use dependency injection through Riverpod for state management
3. THE Decision_Assistant SHALL implement reusable widgets for common UI components
4. THE Decision_Assistant SHALL separate UI logic from business logic and external services
5. THE Decision_Assistant SHALL include comprehensive code comments explaining architectural decisions

### Requirement 12: Error Handling and User Experience

**User Story:** As a user, I want the application to handle errors gracefully and provide clear feedback, so that I can understand what went wrong and how to proceed.

#### Acceptance Criteria

1. WHEN network errors occur, THE Decision_Assistant SHALL display user-friendly error messages
2. WHEN AI service requests fail, THE Decision_Assistant SHALL attempt the fallback model before showing errors
3. WHEN validation errors occur, THE Decision_Assistant SHALL highlight the specific fields with issues
4. THE Decision_Assistant SHALL provide loading indicators during AI processing and data synchronization
5. WHEN critical errors occur, THE Decision_Assistant SHALL log them for debugging while maintaining user privacy