import '../access.dart';

/// Single source of truth for PUBLIC-RELEASE religious content approval.
/// Hard-coded off until qualified Digambara review and explicit final owner
/// approval cover the exact four records, locales, illustrations, and
/// interaction contexts. Intentionally NOT controlled by any build-time flag.
const bool banyanReligiousContentApproved = false;

/// Separate PRIVATE DEVELOPMENT REVIEW flag (defaults off in production and
/// Adventure-only builds). Strictly scoped to the first four candidate records
/// only — never enables all 24 Lanchhanas or public-release approval.
const bool banyanPrivateReview =
    adventureReview && bool.fromEnvironment('BALNADU_BANYAN_PRIVATE_REVIEW');

/// Expansion requires both existing review flags and its own opt-in.
const bool banyanExpansionReview =
    banyanPrivateReview &&
    bool.fromEnvironment('BALNADU_BANYAN_EXPANSION_REVIEW');

/// The exact four candidate record IDs for Banyan Grove.
const Set<String> banyanPrivateReviewRecordIds = <String>{
  'adinatha',
  'ajitanatha',
  'sambhavanatha',
  'abhinandana',
};

/// Exact record IDs eligible for PUBLIC-RELEASE activation once
/// [banyanReligiousContentApproved] is explicitly enabled by the owner.
/// Never expands to all 24 records.
const Set<String> banyanApprovedRecordIds = banyanReligiousContentApproved
    ? banyanPrivateReviewRecordIds
    : <String>{};

/// Record IDs permitted in the current build (empty in production builds).
const Set<String> banyanActiveReviewRecordIds = banyanReligiousContentApproved
    ? banyanPrivateReviewRecordIds
    : banyanPrivateReview
    ? banyanPrivateReviewRecordIds
    : <String>{};

/// Anonymous fixture mechanics are available only in an explicit review build.
const bool banyanFixtureReview =
    adventureReview && bool.fromEnvironment('BALNADU_BANYAN_FIXTURE_REVIEW');
