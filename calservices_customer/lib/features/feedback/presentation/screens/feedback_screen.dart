import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/api_error.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../data/feedback_repository.dart';
import '../../domain/feedback_models.dart';

/// Screen for rating and reviewing completed service via token deep link.
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({
    super.key,
    required this.token,
  });

  final String token;

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  int _overallRating = 5;
  int _punctualityRating = 5;
  int _qualityRating = 5;
  int _behaviorRating = 5;
  final _commentController = TextEditingController();
  final Set<String> _selectedTags = {};
  bool _isLoading = false;
  bool _isSubmitted = false;

  static const _availableTags = [
    'On Time ⏱️',
    'Polite Behavior 🤝',
    'Clean & Tidy 🧹',
    'Expert Quality 🛠️',
    'Reasonable Pricing 💰',
    'Great Communication 📞',
  ];

  static const _ratingLabels = [
    '',
    'Poor 😞',
    'Fair 😐',
    'Good 🙂',
    'Very Good 😊',
    'Excellent! 🌟',
  ];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _isLoading = true);

    final submission = FeedbackSubmission(
      token: widget.token,
      rating: _overallRating,
      punctualityRating: _punctualityRating,
      qualityRating: _qualityRating,
      behaviorRating: _behaviorRating,
      comments: _commentController.text.trim(),
      tags: _selectedTags.toList(),
    );

    final result = await ref
        .read(feedbackRepositoryProvider)
        .submitFeedback(submission);

    if (!mounted) return;
    setState(() => _isLoading = false);

    switch (result) {
      case Success():
        setState(() => _isSubmitted = true);
      case Failure(:final error):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not submit feedback: ${error.message}'),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feedbackAsync = ref.watch(feedbackDetailsProvider(widget.token));

    if (_isSubmitted) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Thank You')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.sentiment_very_satisfied_rounded,
                  color: AppColors.primary,
                  size: 72,
                ),
                const SizedBox(height: 16),
                Text(
                  'Feedback Received!',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your review helps us maintain the highest standards for all service professionals.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Back to Home'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rate Your Experience'),
      ),
      body: feedbackAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: ShimmerCard(height: 250),
        ),
        error: (err, stackTrace) => ErrorStateWidget(
          message: err.toString(),
          onRetry: () => ref.refresh(feedbackDetailsProvider(widget.token)),
        ),
        data: (data) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Service & Technician Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Column(
                    children: [
                      Text(
                        data.serviceTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (data.technicianName != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Serviced by ${data.technicianName}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        'Ref: ${data.requestId}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── 1. Overall Star Rating ──────────────────────────────────
                Text(
                  'How was your overall experience?',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starValue = index + 1;
                    return IconButton(
                      iconSize: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      icon: Icon(
                        starValue <= _overallRating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: starValue <= _overallRating
                            ? AppColors.warning
                            : AppColors.border,
                      ),
                      onPressed: () =>
                          setState(() => _overallRating = starValue),
                    );
                  }),
                ),
                Text(
                  _ratingLabels[_overallRating],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _overallRating >= 4
                        ? AppColors.success
                        : AppColors.primary,
                  ),
                ),

                const SizedBox(height: 28),

                // ── 2. Compliments / Tags ───────────────────────────────────
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'What went well?',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableTags.map((tag) {
                    final isSelected = _selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag, style: const TextStyle(fontSize: 12)),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedTags.add(tag);
                          } else {
                            _selectedTags.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 28),

                // ── 3. Detailed Aspect Ratings ──────────────────────────────
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Detailed Ratings',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _AspectRatingRow(
                  label: 'Punctuality & Arrival',
                  rating: _punctualityRating,
                  onChanged: (r) => setState(() => _punctualityRating = r),
                ),
                _AspectRatingRow(
                  label: 'Work Quality & Precision',
                  rating: _qualityRating,
                  onChanged: (r) => setState(() => _qualityRating = r),
                ),
                _AspectRatingRow(
                  label: 'Behavior & Professionalism',
                  rating: _behaviorRating,
                  onChanged: (r) => setState(() => _behaviorRating = r),
                ),

                const SizedBox(height: 24),

                // ── 4. Comments Box ─────────────────────────────────────────
                TextFormField(
                  controller: _commentController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Share more details (Optional)',
                    hintText:
                        'Tell us what you liked or how we can improve our service...',
                  ),
                ),

                const SizedBox(height: 32),

                // Submit CTA
                FilledButton(
                  onPressed: _isLoading ? null : _handleSubmit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Submit Review'),
                ),

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AspectRatingRow extends StatelessWidget {
  const _AspectRatingRow({
    required this.label,
    required this.rating,
    required this.onChanged,
  });

  final String label;
  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
          Row(
            children: List.generate(5, (i) {
              final v = i + 1;
              return InkWell(
                onTap: () => onChanged(v),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    v <= rating ? Icons.star : Icons.star_border,
                    size: 20,
                    color: v <= rating ? AppColors.warning : AppColors.border,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
