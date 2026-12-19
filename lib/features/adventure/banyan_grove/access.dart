import '../access.dart';

/// No edition, translation, illustration or interaction has been approved.
/// This is intentionally not controlled by a build-time flag.
const banyanReligiousContentApproved = false;

/// Anonymous mechanics are available only in an explicitly requested review.
const banyanFixtureReview =
    adventureReview && bool.fromEnvironment('BALNADU_BANYAN_FIXTURE_REVIEW');
