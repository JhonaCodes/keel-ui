import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('es', 'CO'),
  ];

  /// No description provided for @fleetResumeInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Resume interrupted sessions'**
  String get fleetResumeInterrupted;

  /// No description provided for @fleetResumeHelp.
  ///
  /// In en, this message translates to:
  /// **'Continue in the same worktrees until the original cutoff.'**
  String get fleetResumeHelp;

  /// No description provided for @fleetResumeError.
  ///
  /// In en, this message translates to:
  /// **'Check the workflows, worktrees, deadline and available slots.'**
  String get fleetResumeError;

  /// No description provided for @fleetActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get fleetActive;

  /// No description provided for @fleetHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get fleetHistory;

  /// No description provided for @fleetNew.
  ///
  /// In en, this message translates to:
  /// **'New supervisor'**
  String get fleetNew;

  /// No description provided for @fleetSearch.
  ///
  /// In en, this message translates to:
  /// **'Find a supervisor, goal or project'**
  String get fleetSearch;

  /// No description provided for @fleetSlots.
  ///
  /// In en, this message translates to:
  /// **'Session limit on this device'**
  String get fleetSlots;

  /// No description provided for @fleetSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get fleetSessions;

  /// No description provided for @fleetTimeline.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get fleetTimeline;

  /// No description provided for @fleetEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active supervisors'**
  String get fleetEmpty;

  /// No description provided for @fleetEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a goal, a workflow and a cutoff time to get started.'**
  String get fleetEmptyHelp;

  /// No description provided for @fleetEmptyPast.
  ///
  /// In en, this message translates to:
  /// **'No completed runs yet'**
  String get fleetEmptyPast;

  /// No description provided for @fleetNothing.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get fleetNothing;

  /// No description provided for @fleetHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Finished and cancelled runs will appear here.'**
  String get fleetHistoryHint;

  /// No description provided for @fleetRestore.
  ///
  /// In en, this message translates to:
  /// **'Some local records could not be loaded. New starts are paused.'**
  String get fleetRestore;

  /// No description provided for @fleetName.
  ///
  /// In en, this message translates to:
  /// **'Supervisor name (optional)'**
  String get fleetName;

  /// No description provided for @fleetStop.
  ///
  /// In en, this message translates to:
  /// **'Cancel supervisor'**
  String get fleetStop;

  /// No description provided for @fleetStopHelp.
  ///
  /// In en, this message translates to:
  /// **'Only this supervisor’s sessions and queue will stop. Your files and history will remain.'**
  String get fleetStopHelp;

  /// No description provided for @fleetKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep running'**
  String get fleetKeep;

  /// No description provided for @fleetCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel run'**
  String get fleetCancel;

  /// No description provided for @fleetStopped.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get fleetStopped;

  /// No description provided for @fleetClosed.
  ///
  /// In en, this message translates to:
  /// **'Cutoff reached'**
  String get fleetClosed;

  /// No description provided for @fleetDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get fleetDone;

  /// No description provided for @fleetFail.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get fleetFail;

  /// No description provided for @fleetClosing.
  ///
  /// In en, this message translates to:
  /// **'Finishing in-flight work'**
  String get fleetClosing;

  /// No description provided for @fleetOffline.
  ///
  /// In en, this message translates to:
  /// **'Out of sync'**
  String get fleetOffline;

  /// No description provided for @fleetNeeds.
  ///
  /// In en, this message translates to:
  /// **'Decision pending'**
  String get fleetNeeds;

  /// No description provided for @fleetLimit.
  ///
  /// In en, this message translates to:
  /// **'Budget reached'**
  String get fleetLimit;

  /// No description provided for @fleetAuto.
  ///
  /// In en, this message translates to:
  /// **'Resolve technical decisions automatically'**
  String get fleetAuto;

  /// No description provided for @fleetAsk.
  ///
  /// In en, this message translates to:
  /// **'Manual decisions'**
  String get fleetAsk;

  /// No description provided for @fleetBudget.
  ///
  /// In en, this message translates to:
  /// **'Token threshold'**
  String get fleetBudget;

  /// No description provided for @fleetBudgetHelp.
  ///
  /// In en, this message translates to:
  /// **'Stops new dispatches based on reported usage. In-flight turns can exceed this limit.'**
  String get fleetBudgetHelp;

  /// No description provided for @fleetUnlimited.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get fleetUnlimited;

  /// No description provided for @fleetDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get fleetDelivery;

  /// No description provided for @fleetLocal.
  ///
  /// In en, this message translates to:
  /// **'Local only'**
  String get fleetLocal;

  /// No description provided for @fleetDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft PR'**
  String get fleetDraft;

  /// No description provided for @fleetMerge.
  ///
  /// In en, this message translates to:
  /// **'PR + auto-merge'**
  String get fleetMerge;

  /// No description provided for @fleetGate.
  ///
  /// In en, this message translates to:
  /// **'Only after checks, audit and required reviews.'**
  String get fleetGate;

  /// No description provided for @fleetHelper.
  ///
  /// In en, this message translates to:
  /// **'Select a workflow for each project. Every session gets its own worktree.'**
  String get fleetHelper;

  /// No description provided for @fleetIsolated.
  ///
  /// In en, this message translates to:
  /// **'Local changes only. Sessions sharing a checkout wait their turn.'**
  String get fleetIsolated;

  /// No description provided for @fleetNoFlow.
  ///
  /// In en, this message translates to:
  /// **'Assign a workflow and team before creating a PR.'**
  String get fleetNoFlow;

  /// No description provided for @queueTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get queueTasks;

  /// No description provided for @queuePartial.
  ///
  /// In en, this message translates to:
  /// **'Ended with pending tasks'**
  String get queuePartial;

  /// No description provided for @queueDone.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get queueDone;

  /// No description provided for @queueDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered, still open'**
  String get queueDelivered;

  /// No description provided for @queueBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get queueBlocked;

  /// No description provided for @queueRetry.
  ///
  /// In en, this message translates to:
  /// **'Still pending'**
  String get queueRetry;

  /// No description provided for @queueParked.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your answer'**
  String get queueParked;

  /// No description provided for @queueStuck.
  ///
  /// In en, this message translates to:
  /// **'No progress'**
  String get queueStuck;

  /// No description provided for @queueUntilDone.
  ///
  /// In en, this message translates to:
  /// **'Continue until every task is finished'**
  String get queueUntilDone;

  /// No description provided for @queueUntilDoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Ignores the end time. 7 days at most.'**
  String get queueUntilDoneHelp;

  /// No description provided for @queueNeedsMerge.
  ///
  /// In en, this message translates to:
  /// **'Tasks are closed only with “PR + auto-merge”. In other modes they are delivered and stay open.'**
  String get queueNeedsMerge;

  /// No description provided for @fleetCreated.
  ///
  /// In en, this message translates to:
  /// **'Supervisor created'**
  String get fleetCreated;

  /// No description provided for @fleetConfigured.
  ///
  /// In en, this message translates to:
  /// **'Settings changed'**
  String get fleetConfigured;

  /// No description provided for @fleetApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get fleetApproved;

  /// No description provided for @fleetDenied.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get fleetDenied;

  /// No description provided for @fleetRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair requested'**
  String get fleetRepair;

  /// No description provided for @fleetReopened.
  ///
  /// In en, this message translates to:
  /// **'Step reopened'**
  String get fleetReopened;

  /// No description provided for @fleetAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get fleetAnswered;

  /// No description provided for @fleetAdvised.
  ///
  /// In en, this message translates to:
  /// **'Technical consultation'**
  String get fleetAdvised;

  /// No description provided for @fleetResumed.
  ///
  /// In en, this message translates to:
  /// **'Resumed'**
  String get fleetResumed;

  /// No description provided for @fleetNoLog.
  ///
  /// In en, this message translates to:
  /// **'No events recorded yet'**
  String get fleetNoLog;

  /// No description provided for @fleetWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a slot or a free checkout'**
  String get fleetWaiting;

  /// No description provided for @fleetLocalLabel.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get fleetLocalLabel;

  /// No description provided for @fleetMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get fleetMore;

  /// No description provided for @fleetSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get fleetSettings;

  /// No description provided for @fleetCapacity.
  ///
  /// In en, this message translates to:
  /// **'Slots'**
  String get fleetCapacity;

  /// No description provided for @fleetPending.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get fleetPending;

  /// No description provided for @supervisorTitle.
  ///
  /// In en, this message translates to:
  /// **'Supervisor'**
  String get supervisorTitle;

  /// No description provided for @supervisorLink.
  ///
  /// In en, this message translates to:
  /// **'Connect this desktop to Keel to start a run.'**
  String get supervisorLink;

  /// No description provided for @supervisorOffline.
  ///
  /// In en, this message translates to:
  /// **'Could not sync with Keel. Check the connection and API version.'**
  String get supervisorOffline;

  /// No description provided for @supervisorAdd.
  ///
  /// In en, this message translates to:
  /// **'Add project'**
  String get supervisorAdd;

  /// No description provided for @supervisorGoal.
  ///
  /// In en, this message translates to:
  /// **'Approved objective for this project'**
  String get supervisorGoal;

  /// No description provided for @supervisorStart.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get supervisorStart;

  /// No description provided for @supervisorStop.
  ///
  /// In en, this message translates to:
  /// **'Stop run'**
  String get supervisorStop;

  /// No description provided for @supervisorStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopped locally. Sync pending.'**
  String get supervisorStopping;

  /// No description provided for @supervisorUntil.
  ///
  /// In en, this message translates to:
  /// **'Last dispatch at'**
  String get supervisorUntil;

  /// No description provided for @supervisorHint.
  ///
  /// In en, this message translates to:
  /// **'Keep Keel open. Projects run in parallel. Credit limits retry automatically until the cutoff.'**
  String get supervisorHint;

  /// No description provided for @supervisorQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get supervisorQueued;

  /// No description provided for @supervisorStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting session'**
  String get supervisorStarting;

  /// No description provided for @supervisorRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get supervisorRunning;

  /// No description provided for @supervisorWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for input'**
  String get supervisorWaiting;

  /// No description provided for @supervisorCredits.
  ///
  /// In en, this message translates to:
  /// **'Waiting for credits'**
  String get supervisorCredits;

  /// No description provided for @supervisorFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not run or session failed'**
  String get supervisorFailed;

  /// No description provided for @supervisorFinished.
  ///
  /// In en, this message translates to:
  /// **'Session finished'**
  String get supervisorFinished;

  /// No description provided for @supervisorStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get supervisorStopped;

  /// No description provided for @supervisorOpen.
  ///
  /// In en, this message translates to:
  /// **'Open session'**
  String get supervisorOpen;

  /// No description provided for @supervisorRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove project'**
  String get supervisorRemove;

  /// No description provided for @nightRun.
  ///
  /// In en, this message translates to:
  /// **'Night shift'**
  String get nightRun;

  /// No description provided for @nightNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get nightNow;

  /// No description provided for @nightNew.
  ///
  /// In en, this message translates to:
  /// **'New objective'**
  String get nightNew;

  /// No description provided for @nightCreate.
  ///
  /// In en, this message translates to:
  /// **'New autonomous objective'**
  String get nightCreate;

  /// No description provided for @nightActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get nightActive;

  /// No description provided for @nightReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get nightReady;

  /// No description provided for @nightPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get nightPaused;

  /// No description provided for @nightPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get nightPause;

  /// No description provided for @nightResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get nightResume;

  /// No description provided for @nightObjectives.
  ///
  /// In en, this message translates to:
  /// **'Objectives'**
  String get nightObjectives;

  /// No description provided for @nightMacro.
  ///
  /// In en, this message translates to:
  /// **'Project group'**
  String get nightMacro;

  /// No description provided for @nightAll.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get nightAll;

  /// No description provided for @nightAsk.
  ///
  /// In en, this message translates to:
  /// **'What do you want to achieve?'**
  String get nightAsk;

  /// No description provided for @nightRepos.
  ///
  /// In en, this message translates to:
  /// **'Repositories'**
  String get nightRepos;

  /// No description provided for @nightContext.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get nightContext;

  /// No description provided for @nightDecisions.
  ///
  /// In en, this message translates to:
  /// **'Previous decisions'**
  String get nightDecisions;

  /// No description provided for @nightKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge bases'**
  String get nightKnowledge;

  /// No description provided for @nightRoadmap.
  ///
  /// In en, this message translates to:
  /// **'Specifications and roadmap'**
  String get nightRoadmap;

  /// No description provided for @nightSessions.
  ///
  /// In en, this message translates to:
  /// **'Previous sessions'**
  String get nightSessions;

  /// No description provided for @nightTasks.
  ///
  /// In en, this message translates to:
  /// **'Pending tasks'**
  String get nightTasks;

  /// No description provided for @nightMode.
  ///
  /// In en, this message translates to:
  /// **'Autonomy'**
  String get nightMode;

  /// No description provided for @nightFull.
  ///
  /// In en, this message translates to:
  /// **'Work until the objective is complete'**
  String get nightFull;

  /// No description provided for @nightExisting.
  ///
  /// In en, this message translates to:
  /// **'Only work on existing tasks'**
  String get nightExisting;

  /// No description provided for @nightAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze and generate plan'**
  String get nightAnalyze;

  /// No description provided for @nightPlan.
  ///
  /// In en, this message translates to:
  /// **'Work plan'**
  String get nightPlan;

  /// No description provided for @nightSave.
  ///
  /// In en, this message translates to:
  /// **'Save objective'**
  String get nightSave;

  /// No description provided for @nightPending.
  ///
  /// In en, this message translates to:
  /// **'No objective yet'**
  String get nightPending;

  /// No description provided for @nightStart.
  ///
  /// In en, this message translates to:
  /// **'Start run'**
  String get nightStart;

  /// No description provided for @nightFrom.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get nightFrom;

  /// No description provided for @nightEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get nightEnd;

  /// No description provided for @nightOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get nightOnce;

  /// No description provided for @nightFrequency.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get nightFrequency;

  /// No description provided for @nightLimit.
  ///
  /// In en, this message translates to:
  /// **'Parallel sessions'**
  String get nightLimit;

  /// No description provided for @nightCredits.
  ///
  /// In en, this message translates to:
  /// **'Credit management'**
  String get nightCredits;

  /// No description provided for @nightAuto.
  ///
  /// In en, this message translates to:
  /// **'Resume automatically'**
  String get nightAuto;

  /// No description provided for @nightKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep context and progress'**
  String get nightKeep;

  /// No description provided for @nightRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recover interrupted sessions on restart'**
  String get nightRecovery;

  /// No description provided for @nightProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider switching follows each agent’s configured chain'**
  String get nightProvider;

  /// No description provided for @nightRetry.
  ///
  /// In en, this message translates to:
  /// **'Next retry in'**
  String get nightRetry;

  /// No description provided for @nightReset.
  ///
  /// In en, this message translates to:
  /// **'Renewal time unavailable'**
  String get nightReset;

  /// No description provided for @nightIdle.
  ///
  /// In en, this message translates to:
  /// **'No sessions waiting for credits'**
  String get nightIdle;

  /// No description provided for @nightDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get nightDetails;

  /// No description provided for @nightReport.
  ///
  /// In en, this message translates to:
  /// **'Final report'**
  String get nightReport;

  /// No description provided for @nightAudit.
  ///
  /// In en, this message translates to:
  /// **'Verification and audit'**
  String get nightAudit;

  /// No description provided for @nightDone.
  ///
  /// In en, this message translates to:
  /// **'Run ended'**
  String get nightDone;

  /// No description provided for @nightSources.
  ///
  /// In en, this message translates to:
  /// **'Local references'**
  String get nightSources;

  /// No description provided for @nightReview.
  ///
  /// In en, this message translates to:
  /// **'Review decisions and dependencies, implement the approved scope, test and audit.'**
  String get nightReview;

  /// No description provided for @nightError.
  ///
  /// In en, this message translates to:
  /// **'Unable to read a selected repository. Check its folder and permissions.'**
  String get nightError;

  /// No description provided for @nightBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get nightBack;

  /// No description provided for @nightSettings.
  ///
  /// In en, this message translates to:
  /// **'Run settings'**
  String get nightSettings;

  /// No description provided for @nightSaved.
  ///
  /// In en, this message translates to:
  /// **'Progress saved'**
  String get nightSaved;

  /// No description provided for @nightLocal.
  ///
  /// In en, this message translates to:
  /// **'Leave Keel open on this computer. The deadline also applies offline.'**
  String get nightLocal;

  /// No description provided for @nightCut.
  ///
  /// In en, this message translates to:
  /// **'At cutoff, let running sessions finish'**
  String get nightCut;

  /// No description provided for @nightSummary.
  ///
  /// In en, this message translates to:
  /// **'Generate final report'**
  String get nightSummary;

  /// No description provided for @nightMax.
  ///
  /// In en, this message translates to:
  /// **'Select up to 8 repositories per run.'**
  String get nightMax;

  /// No description provided for @nightNoInputs.
  ///
  /// In en, this message translates to:
  /// **'No additional references found'**
  String get nightNoInputs;

  /// No description provided for @nightEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit objective'**
  String get nightEdit;

  /// No description provided for @nightAuditWait.
  ///
  /// In en, this message translates to:
  /// **'Pending verification'**
  String get nightAuditWait;

  /// No description provided for @buttonApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get buttonApply;

  /// No description provided for @buttonApplySelection.
  ///
  /// In en, this message translates to:
  /// **'Apply selection'**
  String get buttonApplySelection;

  /// No description provided for @buttonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get buttonCancel;

  /// No description provided for @buttonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get buttonCreate;

  /// No description provided for @buttonCreateEntity.
  ///
  /// In en, this message translates to:
  /// **'Create {entity}'**
  String buttonCreateEntity(String entity);

  /// No description provided for @buttonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get buttonDelete;

  /// No description provided for @buttonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get buttonEdit;

  /// No description provided for @buttonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get buttonSave;

  /// No description provided for @buttonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get buttonSearch;

  /// No description provided for @actionCloneVault.
  ///
  /// In en, this message translates to:
  /// **'Clone vault'**
  String get actionCloneVault;

  /// No description provided for @actionCloneAndRead.
  ///
  /// In en, this message translates to:
  /// **'Clone and read'**
  String get actionCloneAndRead;

  /// No description provided for @actionChooseDestinationAndExport.
  ///
  /// In en, this message translates to:
  /// **'Choose destination and export'**
  String get actionChooseDestinationAndExport;

  /// No description provided for @actionExportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get actionExportBackup;

  /// No description provided for @actionExportPackage.
  ///
  /// In en, this message translates to:
  /// **'Export a package'**
  String get actionExportPackage;

  /// No description provided for @actionSaveZip.
  ///
  /// In en, this message translates to:
  /// **'Save the zip…'**
  String get actionSaveZip;

  /// No description provided for @actionImportBackup.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get actionImportBackup;

  /// No description provided for @actionIncludeSecrets.
  ///
  /// In en, this message translates to:
  /// **'Include secrets (with their VALUES)'**
  String get actionIncludeSecrets;

  /// No description provided for @actionReadBackup.
  ///
  /// In en, this message translates to:
  /// **'Read the backup'**
  String get actionReadBackup;

  /// No description provided for @actionRestoreFromVault.
  ///
  /// In en, this message translates to:
  /// **'Restore from the vault'**
  String get actionRestoreFromVault;

  /// No description provided for @actionRestoreSelection.
  ///
  /// In en, this message translates to:
  /// **'Restore selection'**
  String get actionRestoreSelection;

  /// No description provided for @actionBringEverythingAndStart.
  ///
  /// In en, this message translates to:
  /// **'Bring everything and start'**
  String get actionBringEverythingAndStart;

  /// No description provided for @actionUnifyInMain.
  ///
  /// In en, this message translates to:
  /// **'Unify in main'**
  String get actionUnifyInMain;

  /// No description provided for @actionReviewAgain.
  ///
  /// In en, this message translates to:
  /// **'Review again'**
  String get actionReviewAgain;

  /// No description provided for @actionStartFromScratch.
  ///
  /// In en, this message translates to:
  /// **'Start from scratch'**
  String get actionStartFromScratch;

  /// No description provided for @actionReadyEnter.
  ///
  /// In en, this message translates to:
  /// **'All set — continue'**
  String get actionReadyEnter;

  /// No description provided for @labelAgents.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get labelAgents;

  /// No description provided for @labelWorkflows.
  ///
  /// In en, this message translates to:
  /// **'Workflows'**
  String get labelWorkflows;

  /// No description provided for @labelSkills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get labelSkills;

  /// No description provided for @labelProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get labelProject;

  /// No description provided for @labelSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get labelSession;

  /// No description provided for @labelRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get labelRules;

  /// No description provided for @labelHooks.
  ///
  /// In en, this message translates to:
  /// **'Hooks'**
  String get labelHooks;

  /// No description provided for @labelTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get labelTools;

  /// No description provided for @labelIntegrations.
  ///
  /// In en, this message translates to:
  /// **'Integrations'**
  String get labelIntegrations;

  /// No description provided for @labelKnowledgeBases.
  ///
  /// In en, this message translates to:
  /// **'Knowledge Bases'**
  String get labelKnowledgeBases;

  /// No description provided for @labelSecrets.
  ///
  /// In en, this message translates to:
  /// **'Secrets'**
  String get labelSecrets;

  /// No description provided for @labelSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get labelSettings;

  /// No description provided for @messageErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get messageErrorGeneric;

  /// No description provided for @messageErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your network.'**
  String get messageErrorNetwork;

  /// No description provided for @messageErrorFileContainsNothing.
  ///
  /// In en, this message translates to:
  /// **'The file contains nothing applicable.'**
  String get messageErrorFileContainsNothing;

  /// No description provided for @messageErrorBackupContainsNothing.
  ///
  /// In en, this message translates to:
  /// **'The backup contains nothing applicable.'**
  String get messageErrorBackupContainsNothing;

  /// No description provided for @messageSuccessCreated.
  ///
  /// In en, this message translates to:
  /// **'{entity} created successfully.'**
  String messageSuccessCreated(String entity);

  /// No description provided for @messageSuccessSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get messageSuccessSaved;

  /// No description provided for @messageSuccessDeleted.
  ///
  /// In en, this message translates to:
  /// **'{entity} deleted.'**
  String messageSuccessDeleted(String entity);

  /// No description provided for @confirmationDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {entity}?'**
  String confirmationDeleteTitle(String entity);

  /// No description provided for @confirmationDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure? This cannot be undone.'**
  String get confirmationDeleteMessage;

  /// No description provided for @confirmationProceed.
  ///
  /// In en, this message translates to:
  /// **'Proceed'**
  String get confirmationProceed;

  /// No description provided for @placeholderSearchByName.
  ///
  /// In en, this message translates to:
  /// **'Search by name…'**
  String get placeholderSearchByName;

  /// No description provided for @placeholderFilterResults.
  ///
  /// In en, this message translates to:
  /// **'Filter results…'**
  String get placeholderFilterResults;

  /// No description provided for @placeholderAskAboutLine.
  ///
  /// In en, this message translates to:
  /// **'Ask about this line…'**
  String get placeholderAskAboutLine;

  /// No description provided for @hintFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Field required.'**
  String get hintFieldRequired;

  /// No description provided for @hintEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid email.'**
  String get hintEmailInvalid;

  /// No description provided for @hintPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get hintPasswordTooShort;

  /// No description provided for @tooltipWorktreeSeparate.
  ///
  /// In en, this message translates to:
  /// **'Separate worktree'**
  String get tooltipWorktreeSeparate;

  /// No description provided for @tooltipOpenInFinder.
  ///
  /// In en, this message translates to:
  /// **'Open in Finder'**
  String get tooltipOpenInFinder;

  /// No description provided for @tooltipCopyToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy to clipboard'**
  String get tooltipCopyToClipboard;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español (Colombia)'**
  String get languageSpanish;

  /// No description provided for @settingLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingLanguage;

  /// No description provided for @settingTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingTheme;

  /// No description provided for @settingThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingThemeDark;

  /// No description provided for @settingThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingThemeLight;

  /// No description provided for @countAgent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 agent} other {{count} agents}}'**
  String countAgent(int count);

  /// No description provided for @countSession.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 session} other {{count} sessions}}'**
  String countSession(int count);

  /// No description provided for @countWorkflow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 workflow} other {{count} workflows}}'**
  String countWorkflow(int count);

  /// No description provided for @countFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {No results found} =1 {1 result found} other {{count} results found}}'**
  String countFound(int count);

  /// No description provided for @pageTitleSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get pageTitleSettings;

  /// No description provided for @pageTitleSkillsRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered Skills'**
  String get pageTitleSkillsRegistered;

  /// No description provided for @pageTitleSecrets.
  ///
  /// In en, this message translates to:
  /// **'Secrets'**
  String get pageTitleSecrets;

  /// No description provided for @pageTitleHooksRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered Hooks'**
  String get pageTitleHooksRegistered;

  /// No description provided for @pageTitleRulesRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered Rules'**
  String get pageTitleRulesRegistered;

  /// No description provided for @pageTitleTestBoard.
  ///
  /// In en, this message translates to:
  /// **'Test Board'**
  String get pageTitleTestBoard;

  /// No description provided for @pageTitleTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get pageTitleTools;

  /// No description provided for @pageTitleIntegrations.
  ///
  /// In en, this message translates to:
  /// **'Integrations'**
  String get pageTitleIntegrations;

  /// No description provided for @pageTitleMachine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get pageTitleMachine;

  /// No description provided for @pageTitleAgentsRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered Agents'**
  String get pageTitleAgentsRegistered;

  /// No description provided for @pageTitleKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get pageTitleKnowledge;

  /// No description provided for @pageTitleInternalRequirements.
  ///
  /// In en, this message translates to:
  /// **'Internal Requirements'**
  String get pageTitleInternalRequirements;

  /// No description provided for @pageTitleProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get pageTitleProjects;

  /// No description provided for @pageTitleSessionAgents.
  ///
  /// In en, this message translates to:
  /// **'Session Agents'**
  String get pageTitleSessionAgents;

  /// No description provided for @pageTitleImportHooks.
  ///
  /// In en, this message translates to:
  /// **'Import Hooks from Claude Code'**
  String get pageTitleImportHooks;

  /// No description provided for @pageTitleTermsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get pageTitleTermsOfUse;

  /// No description provided for @pageTitleLockedElements.
  ///
  /// In en, this message translates to:
  /// **'Locked Elements'**
  String get pageTitleLockedElements;

  /// No description provided for @pageTitleOpenRequirement.
  ///
  /// In en, this message translates to:
  /// **'Open a Requirement'**
  String get pageTitleOpenRequirement;

  /// No description provided for @pageTitleModifySharedDefault.
  ///
  /// In en, this message translates to:
  /// **'Modify Shared Default'**
  String get pageTitleModifySharedDefault;

  /// No description provided for @pageTitlePasteMCPConfig.
  ///
  /// In en, this message translates to:
  /// **'Paste an MCP Configuration'**
  String get pageTitlePasteMCPConfig;

  /// No description provided for @pageTitleImportBackup.
  ///
  /// In en, this message translates to:
  /// **'Import Backup'**
  String get pageTitleImportBackup;

  /// No description provided for @pageTitleExportPackage.
  ///
  /// In en, this message translates to:
  /// **'Export a Package'**
  String get pageTitleExportPackage;

  /// No description provided for @pageTitleBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get pageTitleBackup;

  /// No description provided for @pageTitleImportPackage.
  ///
  /// In en, this message translates to:
  /// **'Import a Package'**
  String get pageTitleImportPackage;

  /// No description provided for @pageTitleFaults.
  ///
  /// In en, this message translates to:
  /// **'Faults'**
  String get pageTitleFaults;

  /// No description provided for @pageTitleEditQueuedMessage.
  ///
  /// In en, this message translates to:
  /// **'Edit Queued Message'**
  String get pageTitleEditQueuedMessage;

  /// No description provided for @pageTitleRegisteredWorkflows.
  ///
  /// In en, this message translates to:
  /// **'Registered Workflows'**
  String get pageTitleRegisteredWorkflows;

  /// No description provided for @pageTitleUseAgent.
  ///
  /// In en, this message translates to:
  /// **'Use an Agent'**
  String get pageTitleUseAgent;

  /// No description provided for @pageTitleEngineOf.
  ///
  /// In en, this message translates to:
  /// **'Engine for @{member}'**
  String pageTitleEngineOf(String member);

  /// No description provided for @pageTitleRejectClosure.
  ///
  /// In en, this message translates to:
  /// **'Reject Closure'**
  String get pageTitleRejectClosure;

  /// No description provided for @settingWritePermissions.
  ///
  /// In en, this message translates to:
  /// **'Write Permissions'**
  String get settingWritePermissions;

  /// No description provided for @settingScheduledJobsApi.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Jobs API'**
  String get settingScheduledJobsApi;

  /// No description provided for @settingApplyToAllAgents.
  ///
  /// In en, this message translates to:
  /// **'Apply to all agents'**
  String get settingApplyToAllAgents;

  /// No description provided for @settingCanAdministrateSystem.
  ///
  /// In en, this message translates to:
  /// **'Can administer the system'**
  String get settingCanAdministrateSystem;

  /// No description provided for @settingBlocksRequester.
  ///
  /// In en, this message translates to:
  /// **'Blocks the requester'**
  String get settingBlocksRequester;

  /// No description provided for @settingAccessEntireFilesystem.
  ///
  /// In en, this message translates to:
  /// **'Access to entire file system'**
  String get settingAccessEntireFilesystem;

  /// No description provided for @descriptionWritePermissions.
  ///
  /// In en, this message translates to:
  /// **'Reading files, searching, and consulting the web is always allowed. Here you decide what agents can modify. Applies to all.'**
  String get descriptionWritePermissions;

  /// No description provided for @descriptionScheduledJobsApi.
  ///
  /// In en, this message translates to:
  /// **'For external schedulers (cron, keel): POST /projects/<name>/tasks with Bearer token. Loopback only.'**
  String get descriptionScheduledJobsApi;

  /// No description provided for @descriptionLockedElements.
  ///
  /// In en, this message translates to:
  /// **'What an agent cannot change or delete without asking your permission first. The lock is set from each item; here you see them all together.'**
  String get descriptionLockedElements;

  /// No description provided for @labelLockedElements.
  ///
  /// In en, this message translates to:
  /// **'Locked Elements'**
  String get labelLockedElements;

  /// No description provided for @labelAboutKeel.
  ///
  /// In en, this message translates to:
  /// **'About Keel'**
  String get labelAboutKeel;

  /// No description provided for @labelGlobal.
  ///
  /// In en, this message translates to:
  /// **'global'**
  String get labelGlobal;

  /// No description provided for @labelWhatExecutes.
  ///
  /// In en, this message translates to:
  /// **'What executes'**
  String get labelWhatExecutes;

  /// No description provided for @labelChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get labelChat;

  /// No description provided for @labelMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get labelMap;

  /// No description provided for @labelE2e.
  ///
  /// In en, this message translates to:
  /// **'E2E'**
  String get labelE2e;

  /// Shown on the E2E tab when this Keel build lacks the embedded keel_e2e engine.
  ///
  /// In en, this message translates to:
  /// **'This Keel build does not include the keel-e2e engine. Rebuild Keel to include it.'**
  String get e2eEngineBinaryMissing;

  /// No description provided for @labelEngine.
  ///
  /// In en, this message translates to:
  /// **'ENGINE'**
  String get labelEngine;

  /// No description provided for @labelTurns.
  ///
  /// In en, this message translates to:
  /// **'TURNS'**
  String get labelTurns;

  /// No description provided for @labelInput.
  ///
  /// In en, this message translates to:
  /// **'INPUT'**
  String get labelInput;

  /// No description provided for @labelOutput.
  ///
  /// In en, this message translates to:
  /// **'OUTPUT'**
  String get labelOutput;

  /// No description provided for @labelCacheRead.
  ///
  /// In en, this message translates to:
  /// **'CACHE READ'**
  String get labelCacheRead;

  /// No description provided for @labelSecretsEnv.
  ///
  /// In en, this message translates to:
  /// **'Secrets (env)'**
  String get labelSecretsEnv;

  /// No description provided for @labelSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get labelSource;

  /// No description provided for @labelAssistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get labelAssistant;

  /// No description provided for @labelCompactContext.
  ///
  /// In en, this message translates to:
  /// **'Compact context ({percent}%)'**
  String labelCompactContext(int percent);

  /// No description provided for @labelRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get labelRequired;

  /// No description provided for @labelOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get labelOptional;

  /// No description provided for @labelDiff.
  ///
  /// In en, this message translates to:
  /// **'Diff'**
  String get labelDiff;

  /// No description provided for @labelEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get labelEdit;

  /// No description provided for @labelView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get labelView;

  /// No description provided for @labelAdaptiveCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Adaptive Capabilities'**
  String get labelAdaptiveCapabilities;

  /// No description provided for @labelMandatoryContext.
  ///
  /// In en, this message translates to:
  /// **'Mandatory Context'**
  String get labelMandatoryContext;

  /// No description provided for @labelReplansLimit.
  ///
  /// In en, this message translates to:
  /// **'Replans limit: {count}'**
  String labelReplansLimit(int count);

  /// No description provided for @labelReadVerifySubagents.
  ///
  /// In en, this message translates to:
  /// **'Read/verify subagents: {count}'**
  String labelReadVerifySubagents(int count);

  /// No description provided for @labelSharedAuditCycles.
  ///
  /// In en, this message translates to:
  /// **'Shared audit cycles: {count}'**
  String labelSharedAuditCycles(int count);

  /// No description provided for @labelAgentFor.
  ///
  /// In en, this message translates to:
  /// **'Agent for \"{capability}\"'**
  String labelAgentFor(String capability);

  /// No description provided for @buttonNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get buttonNew;

  /// No description provided for @buttonRegisterSkill.
  ///
  /// In en, this message translates to:
  /// **'Register skill'**
  String get buttonRegisterSkill;

  /// No description provided for @buttonCreateSkill.
  ///
  /// In en, this message translates to:
  /// **'Create skill'**
  String get buttonCreateSkill;

  /// No description provided for @buttonReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get buttonReplace;

  /// No description provided for @buttonImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get buttonImport;

  /// No description provided for @buttonRegenerateToken.
  ///
  /// In en, this message translates to:
  /// **'Regenerate token'**
  String get buttonRegenerateToken;

  /// No description provided for @buttonCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get buttonCheckAgain;

  /// No description provided for @settingChatGptCatalog.
  ///
  /// In en, this message translates to:
  /// **'Catalog for ChatGPT desktop'**
  String get settingChatGptCatalog;

  /// No description provided for @chatPcContext.
  ///
  /// In en, this message translates to:
  /// **'Keel opens your regular ChatGPT chat and shares this task, up to eight recent thread messages and four previous ChatGPT exchanges through Keel-PC.'**
  String get chatPcContext;

  /// No description provided for @chatPcWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a reply through Keel-PC.'**
  String get chatPcWaiting;

  /// No description provided for @chatPcReopen.
  ///
  /// In en, this message translates to:
  /// **'Retry from Keel'**
  String get chatPcReopen;

  /// No description provided for @chatPcAccess.
  ///
  /// In en, this message translates to:
  /// **'For automatic sending, enable Keel in System Settings → Privacy & Security → Accessibility, then retry from Keel.'**
  String get chatPcAccess;

  /// No description provided for @chatPcNoDraft.
  ///
  /// In en, this message translates to:
  /// **'Keel could not find this draft with an enabled Send button. Check that you are signed in to ChatGPT, then retry here.'**
  String get chatPcNoDraft;

  /// No description provided for @chatPcAlreadySent.
  ///
  /// In en, this message translates to:
  /// **'Keel already attempted to send this turn. Its reply will appear here when Keel-PC receives it.'**
  String get chatPcAlreadySent;

  /// No description provided for @chatPcAutoMac.
  ///
  /// In en, this message translates to:
  /// **'Automatic sending for this turn is available on macOS.'**
  String get chatPcAutoMac;

  /// No description provided for @chatPcCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy chat instructions'**
  String get chatPcCopy;

  /// No description provided for @chatPcDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Connect Keel-PC and allow writing to the chat workspace in GPT MCP settings.'**
  String get chatPcDisconnected;

  /// No description provided for @chatProbePair.
  ///
  /// In en, this message translates to:
  /// **'Pair ChatGPT test'**
  String get chatProbePair;

  /// No description provided for @chatProbeSend.
  ///
  /// In en, this message translates to:
  /// **'Send a new test'**
  String get chatProbeSend;

  /// No description provided for @chatProbeMessage.
  ///
  /// In en, this message translates to:
  /// **'Message for the paired chat (optional)'**
  String get chatProbeMessage;

  /// No description provided for @chatProbeSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get chatProbeSendMessage;

  /// No description provided for @chatProbeMessageRead.
  ///
  /// In en, this message translates to:
  /// **'The chat read your message. Waiting for its reply.'**
  String get chatProbeMessageRead;

  /// No description provided for @chatProbeInstructions.
  ///
  /// In en, this message translates to:
  /// **'Keep these settings open. Add this server to your desktop client, open open_keel_probe in a regular chat and connect the view before sending the test.'**
  String get chatProbeInstructions;

  /// No description provided for @chatProbePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the chat to collect the test'**
  String get chatProbePending;

  /// No description provided for @chatProbePicked.
  ///
  /// In en, this message translates to:
  /// **'The component collected the test. Waiting for the model.'**
  String get chatProbePicked;

  /// No description provided for @chatProbeRead.
  ///
  /// In en, this message translates to:
  /// **'The client read the two numbers. Waiting for its answer.'**
  String get chatProbeRead;

  /// No description provided for @chatProbeCompleted.
  ///
  /// In en, this message translates to:
  /// **'Keel received the correct sum for this turn.'**
  String get chatProbeCompleted;

  /// No description provided for @chatProbeExpired.
  ///
  /// In en, this message translates to:
  /// **'The test is no longer active.'**
  String get chatProbeExpired;

  /// No description provided for @settingGptMcp.
  ///
  /// In en, this message translates to:
  /// **'GPT MCP'**
  String get settingGptMcp;

  /// No description provided for @descriptionGptMcp.
  ///
  /// In en, this message translates to:
  /// **'ChatGPT works on this PC or on your server through keel-api, with every Keel tool. It only reaches the folders you grant here, and you approve what it asks for.'**
  String get descriptionGptMcp;

  /// No description provided for @labelGptMcpNotStarted.
  ///
  /// In en, this message translates to:
  /// **'GPT MCP is not running'**
  String get labelGptMcpNotStarted;

  /// No description provided for @messageGptMcpTokenMissing.
  ///
  /// In en, this message translates to:
  /// **'Paste this PC\'s relay token into the secret GPT_MCP_RELAY_TOKEN_PC (Secrets) to connect.'**
  String get messageGptMcpTokenMissing;

  /// No description provided for @labelGptMcpOff.
  ///
  /// In en, this message translates to:
  /// **'Off: ChatGPT cannot reach this PC'**
  String get labelGptMcpOff;

  /// No description provided for @labelGptMcpConnecting.
  ///
  /// In en, this message translates to:
  /// **'On, connecting…'**
  String get labelGptMcpConnecting;

  /// No description provided for @labelGptMcpConnected.
  ///
  /// In en, this message translates to:
  /// **'On and connected'**
  String get labelGptMcpConnected;

  /// No description provided for @labelGptMcpChatUrl.
  ///
  /// In en, this message translates to:
  /// **'ChatGPT connector'**
  String get labelGptMcpChatUrl;

  /// No description provided for @labelGptMcpRequests.
  ///
  /// In en, this message translates to:
  /// **'Access requests'**
  String get labelGptMcpRequests;

  /// No description provided for @labelGptMcpFolders.
  ///
  /// In en, this message translates to:
  /// **'Granted folders'**
  String get labelGptMcpFolders;

  /// No description provided for @messageGptMcpNoFolders.
  ///
  /// In en, this message translates to:
  /// **'No folders yet: nothing is reachable until you add one.'**
  String get messageGptMcpNoFolders;

  /// No description provided for @labelGptMcpRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get labelGptMcpRead;

  /// No description provided for @labelGptMcpWrite.
  ///
  /// In en, this message translates to:
  /// **'Read and write'**
  String get labelGptMcpWrite;

  /// No description provided for @buttonGptMcpApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get buttonGptMcpApprove;

  /// No description provided for @buttonGptMcpAddFolder.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get buttonGptMcpAddFolder;

  /// No description provided for @labelGptMcpThisPc.
  ///
  /// In en, this message translates to:
  /// **'This PC'**
  String get labelGptMcpThisPc;

  /// No description provided for @labelGptMcpServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get labelGptMcpServer;

  /// No description provided for @labelGptMcpBrowseIn.
  ///
  /// In en, this message translates to:
  /// **'Folders in {path}'**
  String labelGptMcpBrowseIn(String path);

  /// No description provided for @buttonGptMcpUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get buttonGptMcpUp;

  /// No description provided for @messageGptMcpNoSubfolders.
  ///
  /// In en, this message translates to:
  /// **'No subfolders here.'**
  String get messageGptMcpNoSubfolders;

  /// No description provided for @labelGptMcpNone.
  ///
  /// In en, this message translates to:
  /// **'No access'**
  String get labelGptMcpNone;

  /// No description provided for @hintGptMcpNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder for GPT, inside the folder shown'**
  String get hintGptMcpNewFolder;

  /// No description provided for @buttonGptMcpCreateFolder.
  ///
  /// In en, this message translates to:
  /// **'Create and grant'**
  String get buttonGptMcpCreateFolder;

  /// No description provided for @buttonGptMcpOpenPanel.
  ///
  /// In en, this message translates to:
  /// **'Open the web panel (this PC and the server)'**
  String get buttonGptMcpOpenPanel;

  /// No description provided for @descriptionChatGptCatalog.
  ///
  /// In en, this message translates to:
  /// **'Paste this into ChatGPT desktop so it can read and edit your catalog — skills, rules, workflows, projects, knowledge. It works on the catalog itself; it cannot open sessions or spend model credit. Keel has to be open.'**
  String get descriptionChatGptCatalog;

  /// No description provided for @messageCatalogBridgeNotRunning.
  ///
  /// In en, this message translates to:
  /// **'The catalog is not being served from this window.'**
  String get messageCatalogBridgeNotRunning;

  /// No description provided for @messageCatalogWorkerMissing.
  ///
  /// In en, this message translates to:
  /// **'The worker is not built yet on this machine. Run scripts/build_catalog_mcp_worker.sh and check again.'**
  String get messageCatalogWorkerMissing;

  /// No description provided for @messageCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get messageCopiedToClipboard;

  /// No description provided for @buttonViewLocked.
  ///
  /// In en, this message translates to:
  /// **'View locked…'**
  String get buttonViewLocked;

  /// No description provided for @buttonAskKeelAI.
  ///
  /// In en, this message translates to:
  /// **'Ask Keel AI'**
  String get buttonAskKeelAI;

  /// No description provided for @buttonCreateManually.
  ///
  /// In en, this message translates to:
  /// **'Create manually'**
  String get buttonCreateManually;

  /// No description provided for @buttonRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get buttonRename;

  /// No description provided for @buttonUngroupGroup.
  ///
  /// In en, this message translates to:
  /// **'Ungroup'**
  String get buttonUngroupGroup;

  /// No description provided for @buttonRegisterSecret.
  ///
  /// In en, this message translates to:
  /// **'Register secret'**
  String get buttonRegisterSecret;

  /// No description provided for @buttonLoadValue.
  ///
  /// In en, this message translates to:
  /// **'Load value'**
  String get buttonLoadValue;

  /// No description provided for @buttonNewSession.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get buttonNewSession;

  /// No description provided for @buttonChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get buttonChooseFolder;

  /// No description provided for @buttonReviewAgain.
  ///
  /// In en, this message translates to:
  /// **'Review again'**
  String get buttonReviewAgain;

  /// No description provided for @buttonDefineFormat.
  ///
  /// In en, this message translates to:
  /// **'Define the format'**
  String get buttonDefineFormat;

  /// No description provided for @buttonDocumentation.
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get buttonDocumentation;

  /// No description provided for @buttonTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test the connection'**
  String get buttonTestConnection;

  /// No description provided for @buttonRegisterMCP.
  ///
  /// In en, this message translates to:
  /// **'Register MCP'**
  String get buttonRegisterMCP;

  /// No description provided for @buttonChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose…'**
  String get buttonChoose;

  /// No description provided for @buttonRegisterAgent.
  ///
  /// In en, this message translates to:
  /// **'Register agent'**
  String get buttonRegisterAgent;

  /// No description provided for @buttonTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get buttonTest;

  /// No description provided for @buttonOpenWithSystemApp.
  ///
  /// In en, this message translates to:
  /// **'Open with system app'**
  String get buttonOpenWithSystemApp;

  /// No description provided for @buttonReturnToAgentDefault.
  ///
  /// In en, this message translates to:
  /// **'Return to agent default'**
  String get buttonReturnToAgentDefault;

  /// No description provided for @buttonReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get buttonReview;

  /// No description provided for @buttonRebuildAndReopen.
  ///
  /// In en, this message translates to:
  /// **'Rebuild and reopen'**
  String get buttonRebuildAndReopen;

  /// No description provided for @buttonExport.
  ///
  /// In en, this message translates to:
  /// **'Export…'**
  String get buttonExport;

  /// No description provided for @buttonImportDots.
  ///
  /// In en, this message translates to:
  /// **'Import…'**
  String get buttonImportDots;

  /// No description provided for @buttonBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get buttonBackup;

  /// No description provided for @buttonBackupAndUpload.
  ///
  /// In en, this message translates to:
  /// **'Backup and upload'**
  String get buttonBackupAndUpload;

  /// No description provided for @buttonRestoreDots.
  ///
  /// In en, this message translates to:
  /// **'Restore…'**
  String get buttonRestoreDots;

  /// No description provided for @buttonBring.
  ///
  /// In en, this message translates to:
  /// **'Bring'**
  String get buttonBring;

  /// No description provided for @buttonInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get buttonInstall;

  /// No description provided for @buttonAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask…'**
  String get buttonAsk;

  /// No description provided for @buttonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get buttonClear;

  /// No description provided for @buttonView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get buttonView;

  /// No description provided for @buttonApproveChange.
  ///
  /// In en, this message translates to:
  /// **'Approve change'**
  String get buttonApproveChange;

  /// No description provided for @buttonAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get buttonAddRule;

  /// No description provided for @buttonAddKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Add knowledge'**
  String get buttonAddKnowledge;

  /// No description provided for @buttonApproveAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Approve and continue'**
  String get buttonApproveAndContinue;

  /// No description provided for @buttonOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get buttonOpen;

  /// No description provided for @buttonNewKnowledgeBase.
  ///
  /// In en, this message translates to:
  /// **'New knowledge base'**
  String get buttonNewKnowledgeBase;

  /// No description provided for @buttonContinuePlanning.
  ///
  /// In en, this message translates to:
  /// **'Continue planning'**
  String get buttonContinuePlanning;

  /// No description provided for @buttonImplement.
  ///
  /// In en, this message translates to:
  /// **'Implement'**
  String get buttonImplement;

  /// No description provided for @buttonRegister.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get buttonRegister;

  /// No description provided for @buttonReloadFromDisk.
  ///
  /// In en, this message translates to:
  /// **'Reload from disk'**
  String get buttonReloadFromDisk;

  /// No description provided for @buttonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get buttonClose;

  /// No description provided for @buttonReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get buttonReject;

  /// No description provided for @buttonAssignAndEvaluate.
  ///
  /// In en, this message translates to:
  /// **'Take and evaluate'**
  String get buttonAssignAndEvaluate;

  /// No description provided for @buttonGoToSession.
  ///
  /// In en, this message translates to:
  /// **'Go to session'**
  String get buttonGoToSession;

  /// No description provided for @buttonRejectAndExplain.
  ///
  /// In en, this message translates to:
  /// **'Reject and explain'**
  String get buttonRejectAndExplain;

  /// No description provided for @messageNoSkillsRegistered.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any skills yet.'**
  String get messageNoSkillsRegistered;

  /// No description provided for @messageNoToolsRegistered.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any tools yet.'**
  String get messageNoToolsRegistered;

  /// No description provided for @messageNoRulesRegistered.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any rules yet.'**
  String get messageNoRulesRegistered;

  /// No description provided for @messageApiNotRunning.
  ///
  /// In en, this message translates to:
  /// **'The API is not running in this window.'**
  String get messageApiNotRunning;

  /// No description provided for @messageApiUrl.
  ///
  /// In en, this message translates to:
  /// **'URL: http://127.0.0.1:{port}'**
  String messageApiUrl(int port);

  /// No description provided for @messageApiToken.
  ///
  /// In en, this message translates to:
  /// **'Token: {token}'**
  String messageApiToken(String token);

  /// No description provided for @messageBoardNotFound.
  ///
  /// In en, this message translates to:
  /// **'That board no longer exists.'**
  String get messageBoardNotFound;

  /// No description provided for @messageNoBoardsYet.
  ///
  /// In en, this message translates to:
  /// **'No boards yet'**
  String get messageNoBoardsYet;

  /// No description provided for @messageNoHooksRegistered.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any hooks yet.'**
  String get messageNoHooksRegistered;

  /// No description provided for @messageNoExternalMCPs.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any external MCPs yet.'**
  String get messageNoExternalMCPs;

  /// No description provided for @messageNoProjectsRegistered.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any projects yet.'**
  String get messageNoProjectsRegistered;

  /// No description provided for @messageNoAgentsRegistered.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any agents yet.'**
  String get messageNoAgentsRegistered;

  /// No description provided for @messageNoWorkflowsRegistered.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any workflows yet.'**
  String get messageNoWorkflowsRegistered;

  /// No description provided for @messageNoneYet.
  ///
  /// In en, this message translates to:
  /// **'None yet.'**
  String get messageNoneYet;

  /// No description provided for @messageNoMoreAgentsToAdd.
  ///
  /// In en, this message translates to:
  /// **'No more agents to add.'**
  String get messageNoMoreAgentsToAdd;

  /// No description provided for @messageCouldNotOpenImage.
  ///
  /// In en, this message translates to:
  /// **'Could not open the image: {error}'**
  String messageCouldNotOpenImage(String error);

  /// No description provided for @messageSessionNotFound.
  ///
  /// In en, this message translates to:
  /// **'The session no longer exists.'**
  String get messageSessionNotFound;

  /// No description provided for @messageDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop {name}'**
  String messageDrop(String name);

  /// No description provided for @messageFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File is too large to show a diff.'**
  String get messageFileTooLarge;

  /// No description provided for @messageAskYourAgent.
  ///
  /// In en, this message translates to:
  /// **'Ask your agent something'**
  String get messageAskYourAgent;

  /// No description provided for @messageNoKnowledgeBases.
  ///
  /// In en, this message translates to:
  /// **'There are no knowledge bases yet.'**
  String get messageNoKnowledgeBases;

  /// No description provided for @messageBackupEmpty.
  ///
  /// In en, this message translates to:
  /// **'The backup brings nothing applicable.'**
  String get messageBackupEmpty;

  /// No description provided for @optionCommand.
  ///
  /// In en, this message translates to:
  /// **'A command'**
  String get optionCommand;

  /// No description provided for @optionRegisteredTool.
  ///
  /// In en, this message translates to:
  /// **'A registered tool'**
  String get optionRegisteredTool;

  /// No description provided for @optionGiveToKeelAI.
  ///
  /// In en, this message translates to:
  /// **'Give it to Keel AI (the assistant)'**
  String get optionGiveToKeelAI;

  /// No description provided for @optionIMaintainIt.
  ///
  /// In en, this message translates to:
  /// **'I maintain it'**
  String get optionIMaintainIt;

  /// No description provided for @optionUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Use default ({role})'**
  String optionUseDefault(String role);

  /// No description provided for @optionAnyMember.
  ///
  /// In en, this message translates to:
  /// **'Any member'**
  String get optionAnyMember;

  /// No description provided for @optionNewSession.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get optionNewSession;

  /// No description provided for @optionResumeParentSession.
  ///
  /// In en, this message translates to:
  /// **'Resume parent session'**
  String get optionResumeParentSession;

  /// No description provided for @optionProviderSubagent.
  ///
  /// In en, this message translates to:
  /// **'Provider subagent'**
  String get optionProviderSubagent;

  /// No description provided for @optionManualApproval.
  ///
  /// In en, this message translates to:
  /// **'Manual approval'**
  String get optionManualApproval;

  /// No description provided for @optionAgentProvider.
  ///
  /// In en, this message translates to:
  /// **'Agent\'s ({provider})'**
  String optionAgentProvider(String provider);

  /// No description provided for @optionAgentEffort.
  ///
  /// In en, this message translates to:
  /// **'Agent\'s ({effort})'**
  String optionAgentEffort(String effort);

  /// No description provided for @titleReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get titleReadOnly;

  /// No description provided for @titleRequiresIndependentAgent.
  ///
  /// In en, this message translates to:
  /// **'Requires independent agent'**
  String get titleRequiresIndependentAgent;

  /// No description provided for @subtitleReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Planners and auditors do not write.'**
  String get subtitleReadOnly;

  /// No description provided for @linkWebsite.
  ///
  /// In en, this message translates to:
  /// **'jhonacode.com'**
  String get linkWebsite;

  /// No description provided for @linkCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community on Discord'**
  String get linkCommunity;

  /// No description provided for @tooltipRegisterNew.
  ///
  /// In en, this message translates to:
  /// **'Register new'**
  String get tooltipRegisterNew;

  /// No description provided for @tooltipImportPackage.
  ///
  /// In en, this message translates to:
  /// **'Import a package'**
  String get tooltipImportPackage;

  /// No description provided for @tooltipDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get tooltipDismiss;

  /// No description provided for @messageNoHooksDescription.
  ///
  /// In en, this message translates to:
  /// **'A hook is a command that runs at a point in a turn and that an agent cannot skip: it can stop a tool before use or react afterward. A rule asks; a hook guarantees.'**
  String get messageNoHooksDescription;

  /// No description provided for @labelLlmProviders.
  ///
  /// In en, this message translates to:
  /// **'LLM PROVIDERS'**
  String get labelLlmProviders;

  /// No description provided for @labelOtherSecrets.
  ///
  /// In en, this message translates to:
  /// **'OTHER SECRETS'**
  String get labelOtherSecrets;

  /// No description provided for @suggestionIntro.
  ///
  /// In en, this message translates to:
  /// **'I noticed things you ask for repeatedly — shall we turn them into global skills?'**
  String get suggestionIntro;

  /// No description provided for @suggestionDraftHeader.
  ///
  /// In en, this message translates to:
  /// **'Recurring instruction detected ({count} times). Examples of what you asked for:\\n'**
  String suggestionDraftHeader(int count);

  /// No description provided for @suggestionDraftFooter.
  ///
  /// In en, this message translates to:
  /// **'Write the final instruction here:'**
  String get suggestionDraftFooter;

  /// No description provided for @formTitleRegisterAgent.
  ///
  /// In en, this message translates to:
  /// **'Register agent'**
  String get formTitleRegisterAgent;

  /// No description provided for @formTitleEditAgent.
  ///
  /// In en, this message translates to:
  /// **'Edit registered agent'**
  String get formTitleEditAgent;

  /// No description provided for @formLabelAgentName.
  ///
  /// In en, this message translates to:
  /// **'Name (lowercase, no spaces, max 16)'**
  String get formLabelAgentName;

  /// No description provided for @formLabelAgentRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get formLabelAgentRole;

  /// No description provided for @formLabelAgentRoleHint.
  ///
  /// In en, this message translates to:
  /// **'What this agent does'**
  String get formLabelAgentRoleHint;

  /// No description provided for @formLabelSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System prompt'**
  String get formLabelSystemPrompt;

  /// No description provided for @formLabelProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider (each with its own models)'**
  String get formLabelProvider;

  /// No description provided for @formLabelModel.
  ///
  /// In en, this message translates to:
  /// **'Default model ({provider})'**
  String formLabelModel(String provider);

  /// No description provided for @formLabelEffort.
  ///
  /// In en, this message translates to:
  /// **'Default effort'**
  String get formLabelEffort;

  /// No description provided for @formMessageCanManageSystem.
  ///
  /// In en, this message translates to:
  /// **'Can manage the system'**
  String get formMessageCanManageSystem;

  /// No description provided for @formDescriptionManageSystem.
  ///
  /// In en, this message translates to:
  /// **'Builder agent: receives the same creation tools as Keel AI (skills, rules, tools, agents, workflows, projects) in its 1:1 chats.'**
  String get formDescriptionManageSystem;

  /// No description provided for @formDescriptionKeelAiHooks.
  ///
  /// In en, this message translates to:
  /// **'Keel AI runs without hooks on purpose: it\'s who you ask to disable one that\'s stuck. What you assign here won\'t apply.'**
  String get formDescriptionKeelAiHooks;

  /// No description provided for @formDescriptionHooks.
  ///
  /// In en, this message translates to:
  /// **'They run outside the model, so it can\'t skip them. The rules above are requested; these are enforced.'**
  String get formDescriptionHooks;

  /// No description provided for @formDescriptionRoles.
  ///
  /// In en, this message translates to:
  /// **'Roles your workflows ask for — pick one so this agent covers them:'**
  String get formDescriptionRoles;

  /// No description provided for @formDescriptionRolesHelp.
  ///
  /// In en, this message translates to:
  /// **'Workflow preflight looks for responsibles by this role.'**
  String get formDescriptionRolesHelp;

  /// No description provided for @formConfirmDeleteAgent.
  ///
  /// In en, this message translates to:
  /// **'The \"{name}\" registration will be deleted. This doesn\'t affect chats you already had with this setup.'**
  String formConfirmDeleteAgent(Object name);

  /// No description provided for @formTitleDeleteAgent.
  ///
  /// In en, this message translates to:
  /// **'Delete registered agent'**
  String get formTitleDeleteAgent;

  /// No description provided for @tooltipEditAgent.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get tooltipEditAgent;

  /// No description provided for @tooltipExportAsPackage.
  ///
  /// In en, this message translates to:
  /// **'Export as package'**
  String get tooltipExportAsPackage;

  /// No description provided for @tooltipDeleteAgent.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get tooltipDeleteAgent;

  /// No description provided for @mapStateWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you'**
  String get mapStateWaiting;

  /// No description provided for @mapStateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get mapStateFailed;

  /// No description provided for @labelAskedFor.
  ///
  /// In en, this message translates to:
  /// **'Asked for'**
  String get labelAskedFor;

  /// No description provided for @labelHowReasons.
  ///
  /// In en, this message translates to:
  /// **'How it reasons'**
  String get labelHowReasons;

  /// No description provided for @statusLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get statusLive;

  /// No description provided for @labelWhatDid.
  ///
  /// In en, this message translates to:
  /// **'What it did'**
  String get labelWhatDid;

  /// No description provided for @labelWhatReturned.
  ///
  /// In en, this message translates to:
  /// **'What it returned'**
  String get labelWhatReturned;

  /// No description provided for @labelTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get labelTask;

  /// No description provided for @labelWhatResolved.
  ///
  /// In en, this message translates to:
  /// **'What it resolved'**
  String get labelWhatResolved;

  /// No description provided for @labelAskedAbout.
  ///
  /// In en, this message translates to:
  /// **'Asked about'**
  String get labelAskedAbout;

  /// No description provided for @labelNumbers.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get labelNumbers;

  /// No description provided for @labelMemberOpened.
  ///
  /// In en, this message translates to:
  /// **'Member who opened it'**
  String get labelMemberOpened;

  /// No description provided for @placeholderWriteTo.
  ///
  /// In en, this message translates to:
  /// **'Write to @{name}…'**
  String placeholderWriteTo(String name);

  /// No description provided for @messageNoReasoningVisible.
  ///
  /// In en, this message translates to:
  /// **'Did not leave visible reasoning. With models that don\'t emit it, there\'s nothing to show here.'**
  String get messageNoReasoningVisible;

  /// No description provided for @messageNodeNotResolution.
  ///
  /// In en, this message translates to:
  /// **'This node is not part of a resolution case: it only speaks when consulted.'**
  String get messageNodeNotResolution;

  /// No description provided for @messageNoReasoningYet.
  ///
  /// In en, this message translates to:
  /// **'No reasoning shown yet at this step.'**
  String get messageNoReasoningYet;

  /// No description provided for @messageNodeNotMember.
  ///
  /// In en, this message translates to:
  /// **'This node is no longer a project member, so there\'s no one to write to.'**
  String get messageNodeNotMember;

  /// No description provided for @messageNoConsultRecord.
  ///
  /// In en, this message translates to:
  /// **'Not recorded which phrase was used to call it.'**
  String get messageNoConsultRecord;

  /// No description provided for @messageNoToolsOpened.
  ///
  /// In en, this message translates to:
  /// **'No tools have been opened yet.'**
  String get messageNoToolsOpened;

  /// No description provided for @messageSubagentWriteLocked.
  ///
  /// In en, this message translates to:
  /// **'While running, you cannot write to a subagent: the CLI doesn\'t open that channel. What you write below goes to {parent}, who opened it.'**
  String messageSubagentWriteLocked(String parent);

  /// No description provided for @formLabelHookName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get formLabelHookName;

  /// No description provided for @formHintHookScript.
  ///
  /// In en, this message translates to:
  /// **'Also the name of the script that will be generated.'**
  String get formHintHookScript;

  /// No description provided for @formLabelWhatHookDoes.
  ///
  /// In en, this message translates to:
  /// **'What it does'**
  String get formLabelWhatHookDoes;

  /// No description provided for @formMessageNoEventFilter.
  ///
  /// In en, this message translates to:
  /// **'This event doesn\'t filter: leave it empty.'**
  String get formMessageNoEventFilter;

  /// No description provided for @formHintEventFilter.
  ///
  /// In en, this message translates to:
  /// **'Empty = all. Examples: {matcherHint}'**
  String formHintEventFilter(String matcherHint);

  /// No description provided for @formDescriptionHookScope.
  ///
  /// In en, this message translates to:
  /// **'Brief on purpose: a \"before tool use\" hook: if you reject it, it won\'t be called. A \"after\" one is rarer.'**
  String get formDescriptionHookScope;

  /// No description provided for @formLabelHookRules.
  ///
  /// In en, this message translates to:
  /// **'Which rules does this hook enforce'**
  String get formLabelHookRules;

  /// No description provided for @formDescriptionHookRules.
  ///
  /// In en, this message translates to:
  /// **'Changes nothing about what runs: just marks which of your rules are guaranteed and which are just asked.'**
  String get formDescriptionHookRules;

  /// No description provided for @formLabelWhenHookRuns.
  ///
  /// In en, this message translates to:
  /// **'When it runs'**
  String get formLabelWhenHookRuns;

  /// No description provided for @formLabelWhatHookExecutes.
  ///
  /// In en, this message translates to:
  /// **'What it executes'**
  String get formLabelWhatHookExecutes;

  /// No description provided for @messageNoToolsRegisteredShort.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t registered any tools yet.'**
  String get messageNoToolsRegisteredShort;

  /// No description provided for @formDescriptionHookCode.
  ///
  /// In en, this message translates to:
  /// **'Code travels in backups and can use the secrets you set up. If the admin doesn\'t allow write, a hook from disk won\'t restore on another machine.'**
  String get formDescriptionHookCode;

  /// No description provided for @formLabelHookTimeout.
  ///
  /// In en, this message translates to:
  /// **'Timeout (seconds)'**
  String get formLabelHookTimeout;

  /// No description provided for @formDescriptionHookTimeout.
  ///
  /// In en, this message translates to:
  /// **'Receives the event as JSON on stdin. Exiting with code 2 blocks.'**
  String get formDescriptionHookTimeout;

  /// No description provided for @pageTitleMachineTitle.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get pageTitleMachineTitle;

  /// No description provided for @messageDetectionNotIntegration.
  ///
  /// In en, this message translates to:
  /// **'Detecting is not integrating: those that say \"no adapter\" are on your machine but Keel still doesn\'t know how to talk to them, and can\'t be asked to do it alone.'**
  String get messageDetectionNotIntegration;

  /// No description provided for @labelConsumption.
  ///
  /// In en, this message translates to:
  /// **'Consumption · last 14 days'**
  String get labelConsumption;

  /// No description provided for @messageNoConsumptionYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing measured yet. History starts today: until now, the counters for each turn were read for the context percentage and thrown away, so there\'s no way to know what was spent where. History starts on the day this screen was installed.'**
  String get messageNoConsumptionYet;

  /// No description provided for @labelCacheReadShort.
  ///
  /// In en, this message translates to:
  /// **'CACHE READ'**
  String get labelCacheReadShort;

  /// No description provided for @messageNoTokenCount.
  ///
  /// In en, this message translates to:
  /// **'No measurement — its CLI doesn\'t report tokens'**
  String get messageNoTokenCount;

  /// No description provided for @labelCoresShort.
  ///
  /// In en, this message translates to:
  /// **'{cores} cores'**
  String labelCoresShort(int cores);

  /// No description provided for @messageNotInPath.
  ///
  /// In en, this message translates to:
  /// **'Not in the PATH'**
  String get messageNotInPath;

  /// No description provided for @formLabelWorkflowIntent.
  ///
  /// In en, this message translates to:
  /// **'Intent and when it applies'**
  String get formLabelWorkflowIntent;

  /// No description provided for @formDescriptionWorkflowEngine.
  ///
  /// In en, this message translates to:
  /// **'The engine decides the minimum nodes; you don\'t configure a chain of agents.'**
  String get formDescriptionWorkflowEngine;

  /// No description provided for @labelMaxReplans.
  ///
  /// In en, this message translates to:
  /// **'Replan limit: {count}'**
  String labelMaxReplans(int count);

  /// No description provided for @labelMaxSubagents.
  ///
  /// In en, this message translates to:
  /// **'Read/verify subagents: {count}'**
  String labelMaxSubagents(int count);

  /// No description provided for @labelMaxReviewCycles.
  ///
  /// In en, this message translates to:
  /// **'Shared audit cycles: {count}'**
  String labelMaxReviewCycles(int count);

  /// No description provided for @formLabelWorkflowTitle.
  ///
  /// In en, this message translates to:
  /// **'Visible title'**
  String get formLabelWorkflowTitle;

  /// No description provided for @formLabelWorkflowInstruction.
  ///
  /// In en, this message translates to:
  /// **'Instruction'**
  String get formLabelWorkflowInstruction;

  /// No description provided for @formLabelWorkflowActivation.
  ///
  /// In en, this message translates to:
  /// **'Activation'**
  String get formLabelWorkflowActivation;

  /// No description provided for @formLabelWorkflowExecution.
  ///
  /// In en, this message translates to:
  /// **'Execution'**
  String get formLabelWorkflowExecution;

  /// No description provided for @formDescriptionParentSessionKept.
  ///
  /// In en, this message translates to:
  /// **'The parent session is kept and resumed.'**
  String get formDescriptionParentSessionKept;

  /// No description provided for @formLabelWorkflowOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get formLabelWorkflowOwner;

  /// No description provided for @formDescriptionWorkflowOwner.
  ///
  /// In en, this message translates to:
  /// **'The owner must be different from those who produced its dependencies.'**
  String get formDescriptionWorkflowOwner;

  /// No description provided for @formLabelWorkflowResponsible.
  ///
  /// In en, this message translates to:
  /// **'Responsible for resolution'**
  String get formLabelWorkflowResponsible;

  /// No description provided for @formDescriptionResponsible.
  ///
  /// In en, this message translates to:
  /// **'A responsible integrates evidence and is the only writer.'**
  String get formDescriptionResponsible;

  /// No description provided for @workflowKindMigration.
  ///
  /// In en, this message translates to:
  /// **'Migration'**
  String get workflowKindMigration;

  /// No description provided for @labelAge.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1 {1 day} other {{days} days}}'**
  String labelAge(int days);

  /// No description provided for @labelWeekdayShort.
  ///
  /// In en, this message translates to:
  /// **'Mon, Tue, Wed, Thu, Fri, Sat, Sun'**
  String get labelWeekdayShort;

  /// No description provided for @messageRequirementTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken by @{handle}'**
  String messageRequirementTaken(String handle);

  /// No description provided for @messageRequirementTask.
  ///
  /// In en, this message translates to:
  /// **'Became a task: {taskPath}'**
  String messageRequirementTask(String taskPath);

  /// No description provided for @messagePlanMode.
  ///
  /// In en, this message translates to:
  /// **'Plan mode: propose how they would do it. To actually implement it, \"Take and evaluate\" opens a session.'**
  String get messagePlanMode;

  /// No description provided for @messageRequirementAnswering.
  ///
  /// In en, this message translates to:
  /// **'Answering…'**
  String get messageRequirementAnswering;

  /// No description provided for @messagePlanRequest.
  ///
  /// In en, this message translates to:
  /// **'Ask for a plan — @ to call an agent'**
  String get messagePlanRequest;

  /// No description provided for @messageWriteHere.
  ///
  /// In en, this message translates to:
  /// **'Write here — @ to ask an agent'**
  String get messageWriteHere;

  /// No description provided for @messageRequirementClosed.
  ///
  /// In en, this message translates to:
  /// **'The recipient asked for closure.'**
  String get messageRequirementClosed;

  /// No description provided for @messageOnlyOriginCanClose.
  ///
  /// In en, this message translates to:
  /// **'Only the side that opened it can close — they know if what they needed is there.'**
  String get messageOnlyOriginCanClose;

  /// No description provided for @labelWithWorkflow.
  ///
  /// In en, this message translates to:
  /// **'With which workflow to evaluate'**
  String get labelWithWorkflow;

  /// No description provided for @messageNewSessionOpenedWorkflow.
  ///
  /// In en, this message translates to:
  /// **'Will open a new session in #{workflowName}. Choose the row below for each role.'**
  String messageNewSessionOpenedWorkflow(String workflowName);

  /// No description provided for @formLabelWhatMissing.
  ///
  /// In en, this message translates to:
  /// **'What\'s missing'**
  String get formLabelWhatMissing;

  /// No description provided for @bundleExportNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet.'**
  String get bundleExportNothingYet;

  /// No description provided for @bundleSectionWhatItTakes.
  ///
  /// In en, this message translates to:
  /// **'What it takes'**
  String get bundleSectionWhatItTakes;

  /// No description provided for @bundleSectionWhatItBrings.
  ///
  /// In en, this message translates to:
  /// **'What it brings'**
  String get bundleSectionWhatItBrings;

  /// No description provided for @bundleSectionWhatRecipientSees.
  ///
  /// In en, this message translates to:
  /// **'What the recipient will see'**
  String get bundleSectionWhatRecipientSees;

  /// No description provided for @bundleSectionSecurityReview.
  ///
  /// In en, this message translates to:
  /// **'Security review'**
  String get bundleSectionSecurityReview;

  /// No description provided for @bundleNoFindings.
  ///
  /// In en, this message translates to:
  /// **'no findings'**
  String get bundleNoFindings;

  /// No description provided for @bundleFindingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 finding} other {{count} findings}}'**
  String bundleFindingsCount(int count);

  /// No description provided for @bundleMissingNote.
  ///
  /// In en, this message translates to:
  /// **'This is named but doesn\'t exist on this side, so it won\'t travel:\n{list}'**
  String bundleMissingNote(String list);

  /// No description provided for @bundleSecretsToCreateNote.
  ///
  /// In en, this message translates to:
  /// **'Whoever installs it will need to create these secrets with these names: {names}. The values don\'t travel.'**
  String bundleSecretsToCreateNote(String names);

  /// No description provided for @actionImportPackage.
  ///
  /// In en, this message translates to:
  /// **'Import a package'**
  String get actionImportPackage;

  /// No description provided for @bundleImportIntro.
  ///
  /// In en, this message translates to:
  /// **'A package brings an agent, a workflow or a skill with everything it needs to work: its skills, its rules, its tools, its hooks, its MCP servers and its documentation.'**
  String get bundleImportIntro;

  /// No description provided for @bundleImportSafetyNote.
  ///
  /// In en, this message translates to:
  /// **'Nothing is installed before you see what it brings and what the review found.'**
  String get bundleImportSafetyNote;

  /// No description provided for @actionChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get actionChooseFile;

  /// No description provided for @bundleOrFromLink.
  ///
  /// In en, this message translates to:
  /// **'or from a link'**
  String get bundleOrFromLink;

  /// No description provided for @bundleLinkHint.
  ///
  /// In en, this message translates to:
  /// **'https://…/keel-agent-flutter-expert.zip'**
  String get bundleLinkHint;

  /// No description provided for @actionBring.
  ///
  /// In en, this message translates to:
  /// **'Bring'**
  String get actionBring;

  /// No description provided for @bundleDocumentsLabel.
  ///
  /// In en, this message translates to:
  /// **'documents'**
  String get bundleDocumentsLabel;

  /// No description provided for @bundleSecretsRequiredNote.
  ///
  /// In en, this message translates to:
  /// **'It needs these secrets, which you have to create yourself with these names: {names}. A package never brings values.'**
  String bundleSecretsRequiredNote(String names);

  /// No description provided for @actionInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get actionInstall;

  /// No description provided for @bundleHighRiskAck.
  ///
  /// In en, this message translates to:
  /// **'I read the {count} high-severity findings and want to install it anyway.'**
  String bundleHighRiskAck(int count);

  /// No description provided for @bundleAuditCleanNote.
  ///
  /// In en, this message translates to:
  /// **'I reviewed {count} pieces of text and found nothing known. This isn\'t a guarantee: it only searches for what it knows to search for.'**
  String bundleAuditCleanNote(int count);

  /// No description provided for @bundleRiskLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'SEVERITY {level}'**
  String bundleRiskLevelLabel(String level);

  /// No description provided for @actionSaveAsPng.
  ///
  /// In en, this message translates to:
  /// **'Save as PNG'**
  String get actionSaveAsPng;

  /// No description provided for @codeBlockLineCount.
  ///
  /// In en, this message translates to:
  /// **'{title} · {count, plural, =1 {1 line} other {{count} lines}}'**
  String codeBlockLineCount(String title, int count);

  /// No description provided for @semanticsOpenImageFullSize.
  ///
  /// In en, this message translates to:
  /// **'Attached image, open at full size'**
  String get semanticsOpenImageFullSize;

  /// No description provided for @tooltipOpenFullSize.
  ///
  /// In en, this message translates to:
  /// **'Open at full size'**
  String get tooltipOpenFullSize;

  /// No description provided for @messageImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get messageImageUnavailable;

  /// No description provided for @labelDeletedProject.
  ///
  /// In en, this message translates to:
  /// **'deleted project'**
  String get labelDeletedProject;

  /// No description provided for @labelOpenSince.
  ///
  /// In en, this message translates to:
  /// **'open for {age}'**
  String labelOpenSince(String age);

  /// No description provided for @labelBlockingRequester.
  ///
  /// In en, this message translates to:
  /// **'blocks whoever asks'**
  String get labelBlockingRequester;

  /// No description provided for @durationMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String durationMinutesShort(int count);

  /// No description provided for @durationHoursShort.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String durationHoursShort(int count);

  /// No description provided for @durationDaysShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 day} other {{count} days}}'**
  String durationDaysShort(int count);

  /// No description provided for @messageTakenByYou.
  ///
  /// In en, this message translates to:
  /// **'You took it'**
  String get messageTakenByYou;

  /// No description provided for @labelVerdict.
  ///
  /// In en, this message translates to:
  /// **'VERDICT'**
  String get labelVerdict;

  /// No description provided for @tooltipPlanModeActive.
  ///
  /// In en, this message translates to:
  /// **'Plan mode active: proposes instead of asserting'**
  String get tooltipPlanModeActive;

  /// No description provided for @messageNewRequirementSessionNote.
  ///
  /// In en, this message translates to:
  /// **'It\'s going to open a new session in #{workflowName}. Choose the row of agents that matches this request — evaluating a requirement is rarely the same as resolving a ticket.'**
  String messageNewRequirementSessionNote(String workflowName);

  /// No description provided for @labelProjectNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'a project that no longer exists'**
  String get labelProjectNoLongerExists;

  /// No description provided for @assistantWindowTitle.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistantWindowTitle;

  /// No description provided for @buttonAskKeelAi.
  ///
  /// In en, this message translates to:
  /// **'Ask Keel AI'**
  String get buttonAskKeelAi;

  /// No description provided for @buttonCreateByHand.
  ///
  /// In en, this message translates to:
  /// **'Create by hand'**
  String get buttonCreateByHand;

  /// No description provided for @buttonOverwriteAnyway.
  ///
  /// In en, this message translates to:
  /// **'Overwrite anyway'**
  String get buttonOverwriteAnyway;

  /// No description provided for @hintAskAboutThisLine.
  ///
  /// In en, this message translates to:
  /// **'Ask about this line…'**
  String get hintAskAboutThisLine;

  /// No description provided for @hintQueuedMessage.
  ///
  /// In en, this message translates to:
  /// **'Message that will be sent on the next turn'**
  String get hintQueuedMessage;

  /// No description provided for @hintSessionName.
  ///
  /// In en, this message translates to:
  /// **'Session name'**
  String get hintSessionName;

  /// No description provided for @labelCloseSession.
  ///
  /// In en, this message translates to:
  /// **'Close session'**
  String get labelCloseSession;

  /// No description provided for @labelDeleteIntegration.
  ///
  /// In en, this message translates to:
  /// **'Delete integration'**
  String get labelDeleteIntegration;

  /// No description provided for @labelFileChanged.
  ///
  /// In en, this message translates to:
  /// **'The file changed'**
  String get labelFileChanged;

  /// No description provided for @labelGiveToKeelAi.
  ///
  /// In en, this message translates to:
  /// **'Give it to Keel AI (the assistant)'**
  String get labelGiveToKeelAi;

  /// No description provided for @labelHeadersKeyValue.
  ///
  /// In en, this message translates to:
  /// **'Headers (KEY=value, one per line)'**
  String get labelHeadersKeyValue;

  /// No description provided for @labelKnowledgeBaseAnswers.
  ///
  /// In en, this message translates to:
  /// **'What this base answers'**
  String get labelKnowledgeBaseAnswers;

  /// No description provided for @labelModelWithProvider.
  ///
  /// In en, this message translates to:
  /// **'Model ({provider})'**
  String labelModelWithProvider(String provider);

  /// No description provided for @labelNoBoardsYet.
  ///
  /// In en, this message translates to:
  /// **'No boards yet'**
  String get labelNoBoardsYet;

  /// No description provided for @labelNoSessionOpen.
  ///
  /// In en, this message translates to:
  /// **'No session open'**
  String get labelNoSessionOpen;

  /// No description provided for @labelPasteBlockAsInDocs.
  ///
  /// In en, this message translates to:
  /// **'Paste the block exactly as shown in the docs'**
  String get labelPasteBlockAsInDocs;

  /// No description provided for @labelPasteMcpConfig.
  ///
  /// In en, this message translates to:
  /// **'Paste an MCP configuration'**
  String get labelPasteMcpConfig;

  /// No description provided for @labelProjectPurpose.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get labelProjectPurpose;

  /// No description provided for @labelRequirementContext.
  ///
  /// In en, this message translates to:
  /// **'Context: what they did and why they need it'**
  String get labelRequirementContext;

  /// No description provided for @labelRequirementNeed.
  ///
  /// In en, this message translates to:
  /// **'What is needed'**
  String get labelRequirementNeed;

  /// No description provided for @labelRequirementTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get labelRequirementTitle;

  /// No description provided for @labelSessionAgents.
  ///
  /// In en, this message translates to:
  /// **'Agents for this session'**
  String get labelSessionAgents;

  /// No description provided for @labelSpecification.
  ///
  /// In en, this message translates to:
  /// **'Specification'**
  String get labelSpecification;

  /// No description provided for @labelTermsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get labelTermsOfUse;

  /// No description provided for @labelWhichWorkflowRuns.
  ///
  /// In en, this message translates to:
  /// **'Which workflow runs'**
  String get labelWhichWorkflowRuns;

  /// No description provided for @messageCloseSessionBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes the thread of \"{title}\" and the context the agents built up in it. The project stays the same, with its agents, rules, and documents.'**
  String messageCloseSessionBody(String title);

  /// No description provided for @messageDeleteIntegrationBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" gets deleted. Agents that had it assigned stop receiving its tools.'**
  String messageDeleteIntegrationBody(String name);

  /// No description provided for @messageFileChangedBody.
  ///
  /// In en, this message translates to:
  /// **'This file was modified (for example, the agent edited it) since you opened this window. If you save now, you will overwrite that change with what you have here.'**
  String get messageFileChangedBody;

  /// No description provided for @messageNoAgentsToAdd.
  ///
  /// In en, this message translates to:
  /// **'No more registered agents to add'**
  String get messageNoAgentsToAdd;

  /// No description provided for @messageNoBoardsExplainer.
  ///
  /// In en, this message translates to:
  /// **'A board is a small screen for triggering something against your own app: launch an offer, send yourself a push, hit an endpoint you\'re writing.\n\nThe fastest way is to ask a project agent for it: it reads your code and builds it on its own. It shows up in that project\'s Boards section.'**
  String get messageNoBoardsExplainer;

  /// No description provided for @messageNoExtraAgentsYet.
  ///
  /// In en, this message translates to:
  /// **'None yet.'**
  String get messageNoExtraAgentsYet;

  /// No description provided for @messageNoKnowledgeBasesYet.
  ///
  /// In en, this message translates to:
  /// **'No knowledge base yet.'**
  String get messageNoKnowledgeBasesYet;

  /// No description provided for @messageNoMcpServersRegistered.
  ///
  /// In en, this message translates to:
  /// **'No external MCP registered yet.'**
  String get messageNoMcpServersRegistered;

  /// No description provided for @messageSessionGone.
  ///
  /// In en, this message translates to:
  /// **'The session no longer exists.'**
  String get messageSessionGone;

  /// No description provided for @messageWhichWorkflowRunsNote.
  ///
  /// In en, this message translates to:
  /// **'This session, and no other. A project does jobs of different kinds — building the task folder, resolving a ticket, evaluating a requirement — and each one wants a different row of agents.'**
  String get messageWhichWorkflowRunsNote;

  /// No description provided for @sectionAddToSession.
  ///
  /// In en, this message translates to:
  /// **'Add to this session'**
  String get sectionAddToSession;

  /// No description provided for @sectionProjectMembers.
  ///
  /// In en, this message translates to:
  /// **'Project members (in every session)'**
  String get sectionProjectMembers;

  /// No description provided for @sectionSessionOnly.
  ///
  /// In en, this message translates to:
  /// **'Only in THIS session'**
  String get sectionSessionOnly;

  /// No description provided for @tooltipAgentAnsweringThread.
  ///
  /// In en, this message translates to:
  /// **'An agent is answering in the thread'**
  String get tooltipAgentAnsweringThread;

  /// No description provided for @tooltipGoToLatestMessage.
  ///
  /// In en, this message translates to:
  /// **'Go to the most recent message'**
  String get tooltipGoToLatestMessage;

  /// No description provided for @tooltipGuardrailsAutorun.
  ///
  /// In en, this message translates to:
  /// **'Guardrails that run on their own'**
  String get tooltipGuardrailsAutorun;

  /// No description provided for @tooltipLegendMeaning.
  ///
  /// In en, this message translates to:
  /// **'What each line means'**
  String get tooltipLegendMeaning;

  /// No description provided for @tooltipNewConversation.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get tooltipNewConversation;

  /// No description provided for @tooltipRefreshCatalog.
  ///
  /// In en, this message translates to:
  /// **'Refresh catalog'**
  String get tooltipRefreshCatalog;

  /// No description provided for @tooltipRemoveFromSession.
  ///
  /// In en, this message translates to:
  /// **'Remove from this session'**
  String get tooltipRemoveFromSession;

  /// No description provided for @tooltipRunsCommandsOnYourMachine.
  ///
  /// In en, this message translates to:
  /// **'Runs commands on your machine'**
  String get tooltipRunsCommandsOnYourMachine;

  /// No description provided for @tooltipWorkingNow.
  ///
  /// In en, this message translates to:
  /// **'Working now'**
  String get tooltipWorkingNow;

  /// No description provided for @workflowTitleTaskFormat.
  ///
  /// In en, this message translates to:
  /// **'Build the task format'**
  String get workflowTitleTaskFormat;

  /// No description provided for @workflowTitleVerifyFormat.
  ///
  /// In en, this message translates to:
  /// **'Verify format'**
  String get workflowTitleVerifyFormat;

  /// No description provided for @workflowTitlePlanAndScope.
  ///
  /// In en, this message translates to:
  /// **'Plan and scope'**
  String get workflowTitlePlanAndScope;

  /// No description provided for @workflowTitleSingleEntryPoint.
  ///
  /// In en, this message translates to:
  /// **'Design the single entry point'**
  String get workflowTitleSingleEntryPoint;

  /// No description provided for @workflowTitleImplement.
  ///
  /// In en, this message translates to:
  /// **'Implement with evidence'**
  String get workflowTitleImplement;

  /// No description provided for @workflowTitleCodeAudit.
  ///
  /// In en, this message translates to:
  /// **'Audit code'**
  String get workflowTitleCodeAudit;

  /// No description provided for @workflowTitleCodeCorrection.
  ///
  /// In en, this message translates to:
  /// **'Fix code findings'**
  String get workflowTitleCodeCorrection;

  /// No description provided for @workflowTitleTests.
  ///
  /// In en, this message translates to:
  /// **'Create and adjust tests'**
  String get workflowTitleTests;

  /// No description provided for @workflowTitleTestAudit.
  ///
  /// In en, this message translates to:
  /// **'Audit tests'**
  String get workflowTitleTestAudit;

  /// No description provided for @workflowTitleTestCorrection.
  ///
  /// In en, this message translates to:
  /// **'Fix test findings'**
  String get workflowTitleTestCorrection;

  /// No description provided for @workflowTitleDeviceE2e.
  ///
  /// In en, this message translates to:
  /// **'End-to-end verification on device'**
  String get workflowTitleDeviceE2e;

  /// No description provided for @workflowTitleVerification.
  ///
  /// In en, this message translates to:
  /// **'Closing verification'**
  String get workflowTitleVerification;

  /// No description provided for @workflowTitlePublishApproval.
  ///
  /// In en, this message translates to:
  /// **'Approve publication'**
  String get workflowTitlePublishApproval;

  /// No description provided for @termsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version 1 — August 2026'**
  String get termsVersion;

  /// No description provided for @termsSection1Title.
  ///
  /// In en, this message translates to:
  /// **'1. What Keel is'**
  String get termsSection1Title;

  /// No description provided for @termsSection1Body.
  ///
  /// In en, this message translates to:
  /// **'Keel is a desktop tool that works on top of the agent CLIs you already have installed on your machine. It works fully on your machine: there\'s no Keel account to create and no registration, and if you turn off the internet, Keel still opens.\n\nOptionally, you can connect it to your own Keel API — a server you run yourself — to see your nodes, queue tasks for them and follow what they report. Keel works the same without it.\n\nUsing Keel means accepting these terms. If you disagree with any of them, don\'t use it.'**
  String get termsSection1Body;

  /// No description provided for @termsSection2Title.
  ///
  /// In en, this message translates to:
  /// **'2. Who owns it'**
  String get termsSection2Title;

  /// No description provided for @termsSection2Body.
  ///
  /// In en, this message translates to:
  /// **'Keel — its code, its design, its name, its documentation and everything that comes with it — is the intellectual property of Jhonatan Ortiz (JhonaCode), software engineer. All rights reserved.\n\nIt is not free or open-source software. It isn\'t distributed under MIT, Apache, BSD, GPL, or any other permissive license. Having a copy doesn\'t give you the right to use it: you need the author\'s written permission. The full text is in the LICENSE file.'**
  String get termsSection2Body;

  /// No description provided for @termsSection3Title.
  ///
  /// In en, this message translates to:
  /// **'3. Only downloadable from jhonacode.com'**
  String get termsSection3Title;

  /// No description provided for @termsSection3Body.
  ///
  /// In en, this message translates to:
  /// **'The author exclusively reserves the right to distribute Keel. The ONLY authorized channel is jhonacode.com.\n\nRepublishing, mirroring, uploading to another site, including it in a package repository, an app store, a container image, or any other distribution channel — free or paid — is prohibited. Keel also can\'t be resold, rented, sublicensed, or offered as a service to third parties.'**
  String get termsSection3Body;

  /// No description provided for @termsSection4Title.
  ///
  /// In en, this message translates to:
  /// **'4. Copies that didn\'t come from there'**
  String get termsSection4Title;

  /// No description provided for @termsSection4Body.
  ///
  /// In en, this message translates to:
  /// **'Any copy of Keel obtained outside jhonacode.com is unauthorized, and the author has no way of knowing what was done to it: it may have been modified, bundled with something else, or altered to do something Keel doesn\'t do.\n\nThe author isn\'t responsible for those copies or what they cause, and nothing they do can be attributed to the author. A build modified by a third party isn\'t Keel, even if it\'s called that. If what runs on your machine matters to you, download it from the official site.'**
  String get termsSection4Body;

  /// No description provided for @termsSection5Title.
  ///
  /// In en, this message translates to:
  /// **'5. Keel doesn\'t ask for your data'**
  String get termsSection5Title;

  /// No description provided for @termsSection5Body.
  ///
  /// In en, this message translates to:
  /// **'It doesn\'t ask for your name, email, passwords, or any keys to work. Everything you set up — projects, agents, skills, tools, knowledge bases, chat threads, and settings — is stored on your own machine.\n\nIf you choose to connect to your own Keel API, you sign in to THAT server with its username, password and authenticator code. The password and the code are sent once and never stored; only the session\'s refresh token is kept, in a file only your user can read.\n\nYour secret values never leave in a backup: the backup only carries the names, so you know which ones to fill in on the other end. The scheduled-jobs API only listens on loopback, meaning it can\'t be reached from outside your machine.'**
  String get termsSection5Body;

  /// No description provided for @termsSection6Title.
  ///
  /// In en, this message translates to:
  /// **'6. The only thing that does leave your machine'**
  String get termsSection6Title;

  /// No description provided for @termsSection6Body.
  ///
  /// In en, this message translates to:
  /// **'If this build ships with a reporting channel configured, when something breaks it\'s sent to that channel: the error message, its trace, the Keel file where it happened, your team\'s name, and whether the build is development or production.\n\nIf you connect Keel to your own Keel API, what you do from its panel — signing in, reading your nodes, tasks and sessions, queuing a task, writing to the server\'s Keel AI — travels to that server, which is yours. Nothing goes there unless you sign in.\n\nNothing else is sent. Not your chat content, not your files, not your secrets, not what projects you have. The reporting channel serves one purpose: letting whoever maintains Keel know something failed.'**
  String get termsSection6Body;

  /// No description provided for @termsSection7Title.
  ///
  /// In en, this message translates to:
  /// **'7. Keel is a tool, and you\'re the one steering it'**
  String get termsSection7Title;

  /// No description provided for @termsSection7Body.
  ///
  /// In en, this message translates to:
  /// **'Keel launches agents with the permissions you give them, and those permissions can include full access to your disk. An agent can create, modify, and delete files, run commands, and make commits to your repositories.\n\nYou decide which permissions to grant, over which folders, and what you ask each agent to do. Keel executes those decisions; it doesn\'t make them for you and doesn\'t supervise them. The author isn\'t responsible for how you use the tool or for the consequences of what agents do following your instructions.'**
  String get termsSection7Body;

  /// No description provided for @termsSection8Title.
  ///
  /// In en, this message translates to:
  /// **'8. Your files are yours, and so are your backups'**
  String get termsSection8Title;

  /// No description provided for @termsSection8Body.
  ///
  /// In en, this message translates to:
  /// **'A tool that gives an agent access to your disk can end up with files lost, overwritten, or changed in a way you didn\'t want. That can happen through a Keel bug, an agent error, or an instruction of yours that turned out differently than you intended.\n\nKeeping backups of what matters to you is your responsibility. The author isn\'t liable for data loss or corruption.'**
  String get termsSection8Body;

  /// No description provided for @termsSection9Title.
  ///
  /// In en, this message translates to:
  /// **'9. Not for critical uses'**
  String get termsSection9Title;

  /// No description provided for @termsSection9Body.
  ///
  /// In en, this message translates to:
  /// **'Keel isn\'t designed or tested for environments where a failure would put life, health, safety, or essential infrastructure at risk: medicine, aviation, transportation, energy, industrial control, or similar. Don\'t use it there.'**
  String get termsSection9Body;

  /// No description provided for @termsSection10Title.
  ///
  /// In en, this message translates to:
  /// **'10. What doesn\'t depend on Keel'**
  String get termsSection10Title;

  /// No description provided for @termsSection10Body.
  ///
  /// In en, this message translates to:
  /// **'The agent CLIs and MCP servers you use are third-party. Each has its own terms, its own prices, and its own way of handling what you send it. Keel isn\'t responsible for them, for what they charge, for what they do with the information they receive, or for what they decide to change or discontinue.\n\nComplying with those services\' terms is on you.'**
  String get termsSection10Body;

  /// No description provided for @termsSection11Title.
  ///
  /// In en, this message translates to:
  /// **'11. What you agree not to do'**
  String get termsSection11Title;

  /// No description provided for @termsSection11Body.
  ///
  /// In en, this message translates to:
  /// **'Not copy, modify, translate, or create derivative works of Keel.\nNot reverse-engineer, decompile, or disassemble it, except where the law imperatively allows it.\nNot circumvent or disable any technical protection measure.\nNot remove or hide authorship, copyright, or license notices.\nNot use Keel\'s or JhonaCode\'s name, logo, or image without written permission.\nNot use Keel or any part of it to train machine-learning models or artificial-intelligence systems.\nNot use Keel for anything illegal, or to infringe on third-party rights.'**
  String get termsSection11Body;

  /// No description provided for @termsSection12Title.
  ///
  /// In en, this message translates to:
  /// **'12. If your use causes a problem for the author'**
  String get termsSection12Title;

  /// No description provided for @termsSection12Body.
  ///
  /// In en, this message translates to:
  /// **'If a third party makes a claim over how you used Keel, or over what you did with what it produced, that claim is yours. You agree to keep the author free from any harm, expense, or liability arising from your use of the tool or from breaching these terms.'**
  String get termsSection12Body;

  /// No description provided for @termsSection13Title.
  ///
  /// In en, this message translates to:
  /// **'13. No warranty'**
  String get termsSection13Title;

  /// No description provided for @termsSection13Body.
  ///
  /// In en, this message translates to:
  /// **'Keel is provided AS IS and AS AVAILABLE, without warranty of any kind, express or implied. There\'s no guarantee it will run without errors or interruptions, that it will be available, that it will be compatible with your equipment or tools, or that it will serve any particular purpose.'**
  String get termsSection13Body;

  /// No description provided for @termsSection14Title.
  ///
  /// In en, this message translates to:
  /// **'14. How far liability goes'**
  String get termsSection14Title;

  /// No description provided for @termsSection14Body.
  ///
  /// In en, this message translates to:
  /// **'To the extent the law allows, the author isn\'t liable for indirect, incidental, special, or consequential damages, nor for lost profits, data loss, lost work time, or business interruption, even if advised of that possibility.\n\nIf liability is nonetheless found, its total limit will be what you paid for Keel in the twelve months prior to the event, which in practice is zero: Keel isn\'t sold, and donations aren\'t payment for the software.'**
  String get termsSection14Body;

  /// No description provided for @termsSection15Title.
  ///
  /// In en, this message translates to:
  /// **'15. Donations'**
  String get termsSection15Title;

  /// No description provided for @termsSection15Body.
  ///
  /// In en, this message translates to:
  /// **'If Keel is useful to you and you want to support the work, it\'s appreciated. It\'s entirely voluntary.\n\nA donation is exactly that and nothing more: it isn\'t a purchase, it isn\'t a license, it doesn\'t grant the right to use the software without permission, it doesn\'t include support, it doesn\'t give priority on anything, it doesn\'t create any obligation from the author to the donor, and it isn\'t refunded.'**
  String get termsSection15Body;

  /// No description provided for @termsSection16Title.
  ///
  /// In en, this message translates to:
  /// **'16. When permission ends'**
  String get termsSection16Title;

  /// No description provided for @termsSection16Body.
  ///
  /// In en, this message translates to:
  /// **'Any use outside what\'s authorized immediately and without notice ends all permission granted. A previously granted permission may also be revoked. Upon termination, you must stop using Keel and delete any copies you have.\n\nThe sections on ownership, liability, warranty, and indemnity remain in effect after that.'**
  String get termsSection16Body;

  /// No description provided for @termsSection17Title.
  ///
  /// In en, this message translates to:
  /// **'17. If any clause doesn\'t hold'**
  String get termsSection17Title;

  /// No description provided for @termsSection17Body.
  ///
  /// In en, this message translates to:
  /// **'If a court declares any part of these terms invalid or unenforceable, the rest remains in force, and that part is interpreted as closely as possible to its original intent.\n\nThe author not exercising a right at some point doesn\'t mean giving it up. There\'s no partnership, employment, franchise, or representation of any kind between Keel and you.'**
  String get termsSection17Body;

  /// No description provided for @termsSection18Title.
  ///
  /// In en, this message translates to:
  /// **'18. Governing law'**
  String get termsSection18Title;

  /// No description provided for @termsSection18Body.
  ///
  /// In en, this message translates to:
  /// **'These terms are governed by the laws of the author\'s country of residence, and any dispute is submitted to the competent courts of that place.'**
  String get termsSection18Body;

  /// No description provided for @termsSection19Title.
  ///
  /// In en, this message translates to:
  /// **'19. These terms can change'**
  String get termsSection19Title;

  /// No description provided for @termsSection19Body.
  ///
  /// In en, this message translates to:
  /// **'If they change, the version that applies is the one this screen shows. Continuing to use Keel after a change means you accept it.'**
  String get termsSection19Body;

  /// No description provided for @termsSection20Title.
  ///
  /// In en, this message translates to:
  /// **'20. Contact'**
  String get termsSection20Title;

  /// No description provided for @termsSection20Body.
  ///
  /// In en, this message translates to:
  /// **'To request permission for a use, donate, report something, or any other inquiry: jhonacode.com'**
  String get termsSection20Body;

  /// No description provided for @messageWriteToAgent.
  ///
  /// In en, this message translates to:
  /// **'Write something to your agent'**
  String get messageWriteToAgent;

  /// No description provided for @skillAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'The skill \"{name}\" already existed, I reused it.'**
  String skillAlreadyExists(String name);

  /// No description provided for @ruleAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'The rule \"{name}\" already existed, I reused it.'**
  String ruleAlreadyExists(String name);

  /// No description provided for @toolAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'The tool \"{name}\" already existed, I reused it.'**
  String toolAlreadyExists(String name);

  /// No description provided for @skillCreated.
  ///
  /// In en, this message translates to:
  /// **'I created the skill \"{name}\".'**
  String skillCreated(String name);

  /// No description provided for @ruleCreated.
  ///
  /// In en, this message translates to:
  /// **'I created the rule \"{name}\".'**
  String ruleCreated(String name);

  /// No description provided for @handleReserved.
  ///
  /// In en, this message translates to:
  /// **'The handle \"{handle}\" is reserved.'**
  String handleReserved(String handle);

  /// No description provided for @keelAiModifyBlocked.
  ///
  /// In en, this message translates to:
  /// **'Keel AI requested to modify a locked element.'**
  String get keelAiModifyBlocked;

  /// No description provided for @formEditEntity.
  ///
  /// In en, this message translates to:
  /// **'Edit {entity}'**
  String formEditEntity(Object entity);

  /// No description provided for @formRegisterEntity.
  ///
  /// In en, this message translates to:
  /// **'Register {entity}'**
  String formRegisterEntity(Object entity);

  /// No description provided for @formName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get formName;

  /// No description provided for @formEnvironmentVariableName.
  ///
  /// In en, this message translates to:
  /// **'Environment variable name'**
  String get formEnvironmentVariableName;

  /// No description provided for @formWorkingDirectory.
  ///
  /// In en, this message translates to:
  /// **'Working directory'**
  String get formWorkingDirectory;

  /// No description provided for @formChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose…'**
  String get formChoose;

  /// No description provided for @formSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get formSave;

  /// No description provided for @formCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get formCreate;

  /// No description provided for @formGlobalSkill.
  ///
  /// In en, this message translates to:
  /// **'Global skill'**
  String get formGlobalSkill;

  /// No description provided for @formGlobalSkillDescription.
  ///
  /// In en, this message translates to:
  /// **'All agents receive it on every turn without assigning it.'**
  String get formGlobalSkillDescription;

  /// No description provided for @formSkillContent.
  ///
  /// In en, this message translates to:
  /// **'Content (instructions to inject)'**
  String get formSkillContent;

  /// No description provided for @formToolDescription.
  ///
  /// In en, this message translates to:
  /// **'Description for the agent: what it does, when to use it, and what each positional argument means'**
  String get formToolDescription;

  /// No description provided for @formStoredValue.
  ///
  /// In en, this message translates to:
  /// **'Value loaded  ••••••••'**
  String get formStoredValue;

  /// No description provided for @formNewValueKeepCurrent.
  ///
  /// In en, this message translates to:
  /// **'New value (empty = keep current)'**
  String get formNewValueKeepCurrent;

  /// No description provided for @formValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get formValue;

  /// No description provided for @formValueDescription.
  ///
  /// In en, this message translates to:
  /// **'It never passes through a model. It is injected as a credential only into the provider, tool, or MCP that declares it.'**
  String get formValueDescription;

  /// No description provided for @formBoardDescription.
  ///
  /// In en, this message translates to:
  /// **'The fastest option is to ask a project agent: it reads your code or OpenAPI and builds it. Use this to refine it or write it yourself.'**
  String get formBoardDescription;

  /// No description provided for @formWorkflowName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get formWorkflowName;

  /// No description provided for @formWorkflowCaseType.
  ///
  /// In en, this message translates to:
  /// **'Case type'**
  String get formWorkflowCaseType;

  /// No description provided for @formRequiredRules.
  ///
  /// In en, this message translates to:
  /// **'Required rules'**
  String get formRequiredRules;

  /// No description provided for @formRequiredKnowledgeBases.
  ///
  /// In en, this message translates to:
  /// **'Required knowledge bases'**
  String get formRequiredKnowledgeBases;

  /// No description provided for @formCommaSeparatedNames.
  ///
  /// In en, this message translates to:
  /// **'Names separated by commas.'**
  String get formCommaSeparatedNames;

  /// No description provided for @validationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required.'**
  String get validationNameRequired;

  /// No description provided for @validationMaxCharacters.
  ///
  /// In en, this message translates to:
  /// **'Maximum {count} characters.'**
  String validationMaxCharacters(Object count);

  /// No description provided for @validationNoSpaces.
  ///
  /// In en, this message translates to:
  /// **'Spaces are not allowed.'**
  String get validationNoSpaces;

  /// No description provided for @validationLowercaseOnly.
  ///
  /// In en, this message translates to:
  /// **'Use lowercase letters only.'**
  String get validationLowercaseOnly;

  /// No description provided for @validationBoardKey.
  ///
  /// In en, this message translates to:
  /// **'Use lowercase letters, numbers, and \"_\", starting with a letter (max. 32).'**
  String get validationBoardKey;

  /// No description provided for @assistantWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'I am Keel AI'**
  String get assistantWelcomeTitle;

  /// No description provided for @assistantWelcomeDescription.
  ///
  /// In en, this message translates to:
  /// **'I can register any of these for you in the conversation. Tap an example to try it.'**
  String get assistantWelcomeDescription;

  /// No description provided for @assistantExampleProject.
  ///
  /// In en, this message translates to:
  /// **'Create a project to review PRs with two agents.'**
  String get assistantExampleProject;

  /// No description provided for @assistantExampleAgent.
  ///
  /// In en, this message translates to:
  /// **'Register a security reviewer agent and assign it the skill you just created.'**
  String get assistantExampleAgent;

  /// No description provided for @assistantExampleWorkflow.
  ///
  /// In en, this message translates to:
  /// **'Create a workflow for bugs with implementation and a review gate.'**
  String get assistantExampleWorkflow;

  /// No description provided for @assistantExampleSkill.
  ///
  /// In en, this message translates to:
  /// **'Create a skill with this project\'s style rules.'**
  String get assistantExampleSkill;

  /// No description provided for @assistantExampleRule.
  ///
  /// In en, this message translates to:
  /// **'Add a rule that forbids obvious comments in the code.'**
  String get assistantExampleRule;

  /// No description provided for @labelEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get labelEnabled;

  /// No description provided for @labelDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get labelDisabled;

  /// No description provided for @navAssistantTooltip.
  ///
  /// In en, this message translates to:
  /// **'Keel AI assistant'**
  String get navAssistantTooltip;

  /// No description provided for @navRegisteredAgents.
  ///
  /// In en, this message translates to:
  /// **'Registered agents'**
  String get navRegisteredAgents;

  /// No description provided for @navTestBoards.
  ///
  /// In en, this message translates to:
  /// **'Test boards'**
  String get navTestBoards;

  /// No description provided for @navMcpIntegrations.
  ///
  /// In en, this message translates to:
  /// **'MCP integrations'**
  String get navMcpIntegrations;

  /// No description provided for @navKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get navKnowledge;

  /// No description provided for @navMachine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get navMachine;

  /// No description provided for @navBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get navBackup;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @mapLaneBack.
  ///
  /// In en, this message translates to:
  /// **'back'**
  String get mapLaneBack;

  /// No description provided for @mapLaneForward.
  ///
  /// In en, this message translates to:
  /// **'forward'**
  String get mapLaneForward;

  /// No description provided for @mapLaneDelegate.
  ///
  /// In en, this message translates to:
  /// **'delegate'**
  String get mapLaneDelegate;

  /// No description provided for @mapViewQuery.
  ///
  /// In en, this message translates to:
  /// **'View the full query'**
  String get mapViewQuery;

  /// No description provided for @mapZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out  ⌘−'**
  String get mapZoomOut;

  /// No description provided for @mapZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in  ⌘+'**
  String get mapZoomIn;

  /// No description provided for @mapFit.
  ///
  /// In en, this message translates to:
  /// **'Fit everything on screen  ⌘0'**
  String get mapFit;

  /// No description provided for @mapFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow the node taking its turn'**
  String get mapFollow;

  /// No description provided for @mapHelp.
  ///
  /// In en, this message translates to:
  /// **'drag = pan · ⌘ + scroll = zoom'**
  String get mapHelp;

  /// No description provided for @mapEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'This project has no nodes to map yet'**
  String get mapEmptyTitle;

  /// No description provided for @mapEmptyDescription.
  ///
  /// In en, this message translates to:
  /// **'Add members and a workflow. The map opens with the roster in place, idle, before anything runs.'**
  String get mapEmptyDescription;

  /// No description provided for @chatCreateSession.
  ///
  /// In en, this message translates to:
  /// **'Create a session to get started'**
  String get chatCreateSession;

  /// No description provided for @chatAskForPlan.
  ///
  /// In en, this message translates to:
  /// **'Ask for a plan…'**
  String get chatAskForPlan;

  /// No description provided for @chatSessionPrompt.
  ///
  /// In en, this message translates to:
  /// **'What do you need in this #{project} session?'**
  String chatSessionPrompt(Object project);

  /// No description provided for @chatMessagePrompt.
  ///
  /// In en, this message translates to:
  /// **'Message to #{project}'**
  String chatMessagePrompt(Object project);

  /// No description provided for @chatStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get chatStop;

  /// No description provided for @chatQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue for later'**
  String get chatQueue;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatSessionsCreatedByButton.
  ///
  /// In en, this message translates to:
  /// **'Sessions are created with the \"New session\" button.'**
  String get chatSessionsCreatedByButton;

  /// No description provided for @chatRunsPreflight.
  ///
  /// In en, this message translates to:
  /// **'The workflow preflight runs in this session.'**
  String get chatRunsPreflight;

  /// No description provided for @chatQueueHelp.
  ///
  /// In en, this message translates to:
  /// **'You can queue messages, schedule them for the end of the turn, or interrupt and send them now.'**
  String get chatQueueHelp;

  /// No description provided for @chatWorkflowHelp.
  ///
  /// In en, this message translates to:
  /// **'The workflow coordinates the graph. Write whenever you want to correct the course; it is recorded on the active node.'**
  String get chatWorkflowHelp;

  /// No description provided for @chatReferencesHelp.
  ///
  /// In en, this message translates to:
  /// **'References: / directories · @ agents · \$ skills and rules · # knowledge'**
  String get chatReferencesHelp;

  /// No description provided for @labelNoOpenSession.
  ///
  /// In en, this message translates to:
  /// **'No session open'**
  String get labelNoOpenSession;

  /// No description provided for @labelSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Session: {title}'**
  String labelSessionTitle(Object title);

  /// No description provided for @labelContextUsage.
  ///
  /// In en, this message translates to:
  /// **'context {percent}%'**
  String labelContextUsage(Object percent);

  /// No description provided for @assistantLegacyBlocked.
  ///
  /// In en, this message translates to:
  /// **'The automatic block was not executed: it tried to change locked elements ({names}). Use the MCP tools with change_intent and change_reason to request permission.'**
  String assistantLegacyBlocked(Object names);

  /// No description provided for @assistantSkillExists.
  ///
  /// In en, this message translates to:
  /// **'The skill \"{name}\" already existed; I reused it.'**
  String assistantSkillExists(Object name);

  /// No description provided for @assistantSkillCreated.
  ///
  /// In en, this message translates to:
  /// **'I created the skill \"{name}\"{suffix}.'**
  String assistantSkillCreated(Object name, Object suffix);

  /// No description provided for @assistantRuleExists.
  ///
  /// In en, this message translates to:
  /// **'The rule \"{name}\" already existed; I reused it.'**
  String assistantRuleExists(Object name);

  /// No description provided for @assistantRuleCreated.
  ///
  /// In en, this message translates to:
  /// **'I created the rule \"{name}\".'**
  String assistantRuleCreated(Object name);

  /// No description provided for @assistantToolExists.
  ///
  /// In en, this message translates to:
  /// **'The tool \"{name}\" already existed; I reused it.'**
  String assistantToolExists(Object name);

  /// No description provided for @assistantToolCreated.
  ///
  /// In en, this message translates to:
  /// **'I created the tool \"{name}\" ({runtime}).'**
  String assistantToolCreated(Object name, Object runtime);

  /// No description provided for @assistantAgentCreated.
  ///
  /// In en, this message translates to:
  /// **'I registered @{handle}.{details}'**
  String assistantAgentCreated(Object details, Object handle);

  /// No description provided for @assistantAgentUpdated.
  ///
  /// In en, this message translates to:
  /// **'I updated @{handle}.{details}'**
  String assistantAgentUpdated(Object details, Object handle);

  /// No description provided for @assistantWorkflowCreated.
  ///
  /// In en, this message translates to:
  /// **'I created the workflow \"{name}\" ({kind}).'**
  String assistantWorkflowCreated(Object kind, Object name);

  /// No description provided for @assistantProjectCreated.
  ///
  /// In en, this message translates to:
  /// **'I created the project \"{name}\".'**
  String assistantProjectCreated(Object name);

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version {version} available. Click to download.'**
  String updateAvailable(Object version);

  /// No description provided for @readingInstalledVersion.
  ///
  /// In en, this message translates to:
  /// **'Reading installed version'**
  String get readingInstalledVersion;

  /// No description provided for @reviewVersion.
  ///
  /// In en, this message translates to:
  /// **'Keel {version}. Click to check.'**
  String reviewVersion(Object version);

  /// No description provided for @faultsLabel.
  ///
  /// In en, this message translates to:
  /// **'Faults'**
  String get faultsLabel;

  /// No description provided for @faultsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing broken — all clear'**
  String get faultsNone;

  /// No description provided for @faultsOne.
  ///
  /// In en, this message translates to:
  /// **'1 unseen fault'**
  String get faultsOne;

  /// No description provided for @faultsMany.
  ///
  /// In en, this message translates to:
  /// **'{count} unseen faults'**
  String faultsMany(Object count);

  /// No description provided for @machineUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new Keel version is available'**
  String get machineUpdateAvailable;

  /// No description provided for @machineStatus.
  ///
  /// In en, this message translates to:
  /// **'Services, usage, and machine status'**
  String get machineStatus;

  /// No description provided for @machineOneWork.
  ///
  /// In en, this message translates to:
  /// **'1 job in progress'**
  String get machineOneWork;

  /// No description provided for @machineManyWork.
  ///
  /// In en, this message translates to:
  /// **'{count} jobs in progress'**
  String machineManyWork(Object count);

  /// No description provided for @backupBusy.
  ///
  /// In en, this message translates to:
  /// **'Backing up'**
  String get backupBusy;

  /// No description provided for @backupLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupLabel;

  /// No description provided for @backupSaving.
  ///
  /// In en, this message translates to:
  /// **'Writing the backup without interrupting you'**
  String get backupSaving;

  /// No description provided for @backupReady.
  ///
  /// In en, this message translates to:
  /// **'Backup is current and uploaded remotely'**
  String get backupReady;

  /// No description provided for @mapLegend.
  ///
  /// In en, this message translates to:
  /// **'Legend'**
  String get mapLegend;

  /// No description provided for @fileTypeImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get fileTypeImages;

  /// No description provided for @chatFilterSystem.
  ///
  /// In en, this message translates to:
  /// **'system'**
  String get chatFilterSystem;

  /// No description provided for @chatFilterSubagents.
  ///
  /// In en, this message translates to:
  /// **'subagents'**
  String get chatFilterSubagents;

  /// No description provided for @chatFilterAll.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get chatFilterAll;

  /// No description provided for @chatStepLabel.
  ///
  /// In en, this message translates to:
  /// **'step: {title}'**
  String chatStepLabel(Object title);

  /// No description provided for @chatNoticeWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get chatNoticeWarningTitle;

  /// No description provided for @chatNoticeFailureTitle.
  ///
  /// In en, this message translates to:
  /// **'Failure'**
  String get chatNoticeFailureTitle;

  /// No description provided for @chatNoticeInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get chatNoticeInfoTitle;

  /// No description provided for @chatRetryStep.
  ///
  /// In en, this message translates to:
  /// **'Retry «{title}»'**
  String chatRetryStep(Object title);

  /// No description provided for @buttonDeleteAgent.
  ///
  /// In en, this message translates to:
  /// **'Delete agent'**
  String get buttonDeleteAgent;

  /// No description provided for @deleteAgentConfirmation.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" and its chat history will be deleted.'**
  String deleteAgentConfirmation(Object name);

  /// No description provided for @emptyProjectsHint.
  ///
  /// In en, this message translates to:
  /// **'None yet. Create one so multiple agents can work on the same repo.'**
  String get emptyProjectsHint;

  /// No description provided for @emptyAgentsHint.
  ///
  /// In en, this message translates to:
  /// **'None open. Use a registered agent to talk to it directly, without a project.'**
  String get emptyAgentsHint;

  /// No description provided for @filesystemAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Give access to the entire file system'**
  String get filesystemAccessTitle;

  /// No description provided for @filesystemAccessBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be able to read and write in any folder on the computer, not only your user folder.'**
  String filesystemAccessBody(Object name);

  /// No description provided for @filesystemAccessGrant.
  ///
  /// In en, this message translates to:
  /// **'Give access'**
  String get filesystemAccessGrant;

  /// No description provided for @filesystemAccessEnabledTooltip.
  ///
  /// In en, this message translates to:
  /// **'Has access to the entire file system (click to remove it)'**
  String get filesystemAccessEnabledTooltip;

  /// No description provided for @filesystemAccessGrantTooltip.
  ///
  /// In en, this message translates to:
  /// **'Give access to the entire file system'**
  String get filesystemAccessGrantTooltip;

  /// No description provided for @noOpenRequirements.
  ///
  /// In en, this message translates to:
  /// **'No open requirements in either direction.'**
  String get noOpenRequirements;

  /// No description provided for @labelSubagents.
  ///
  /// In en, this message translates to:
  /// **'subagents'**
  String get labelSubagents;

  /// No description provided for @useAgentTitle.
  ///
  /// In en, this message translates to:
  /// **'Use an agent'**
  String get useAgentTitle;

  /// No description provided for @filesystemAccessSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This is decided here, not when registering the agent: the same agent can have different permissions depending on where you use it.'**
  String get filesystemAccessSubtitle;

  /// No description provided for @chatHintStreaming.
  ///
  /// In en, this message translates to:
  /// **'It will be sent when the turn ends…'**
  String get chatHintStreaming;

  /// No description provided for @chatHintPlan.
  ///
  /// In en, this message translates to:
  /// **'Ask for a plan…'**
  String get chatHintPlan;

  /// No description provided for @chatHintMessage.
  ///
  /// In en, this message translates to:
  /// **'Write a message…'**
  String get chatHintMessage;

  /// No description provided for @noAgentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No agents registered yet'**
  String get noAgentsTitle;

  /// No description provided for @noAgentsDescription.
  ///
  /// In en, this message translates to:
  /// **'Register one to make it available everywhere: for direct conversations, projects, and workflow steps that find agents by role.'**
  String get noAgentsDescription;

  /// Sidebar string: sidebarSectionProjects
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get sidebarSectionProjects;

  /// Sidebar string: sidebarSectionSessions
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sidebarSectionSessions;

  /// Sidebar string: sidebarSectionStatus
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get sidebarSectionStatus;

  /// Sidebar string: sidebarSectionLooseAgents
  ///
  /// In en, this message translates to:
  /// **'LOOSE AGENTS'**
  String get sidebarSectionLooseAgents;

  /// Sidebar string: sidebarTooltipManageAgents
  ///
  /// In en, this message translates to:
  /// **'Register or edit agents'**
  String get sidebarTooltipManageAgents;

  /// Sidebar string: sidebarTooltipUseAgent
  ///
  /// In en, this message translates to:
  /// **'Use a registered agent'**
  String get sidebarTooltipUseAgent;

  /// Sidebar string: sidebarTooltipManageProjects
  ///
  /// In en, this message translates to:
  /// **'Manage projects'**
  String get sidebarTooltipManageProjects;

  /// Sidebar string: sidebarTooltipNewProject
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get sidebarTooltipNewProject;

  /// Sidebar string: sidebarHintProjectName
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get sidebarHintProjectName;

  /// Sidebar string: sidebarTooltipReadOnlyProject
  ///
  /// In en, this message translates to:
  /// **'I do not maintain it: read-only'**
  String get sidebarTooltipReadOnlyProject;

  /// Sidebar string: sidebarTooltipOneSessionWorking
  ///
  /// In en, this message translates to:
  /// **'One session working'**
  String get sidebarTooltipOneSessionWorking;

  /// Sidebar string: sidebarTooltipSessionsWorking
  ///
  /// In en, this message translates to:
  /// **'{count} sessions working'**
  String sidebarTooltipSessionsWorking(int count);

  /// Sidebar string: sidebarSectionBoards
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get sidebarSectionBoards;

  /// Sidebar string: sidebarNewBoard
  ///
  /// In en, this message translates to:
  /// **'New board'**
  String get sidebarNewBoard;

  /// Sidebar string: sidebarTooltipDeleteBoard
  ///
  /// In en, this message translates to:
  /// **'Delete board'**
  String get sidebarTooltipDeleteBoard;

  /// Sidebar string: sidebarSectionRequirements
  ///
  /// In en, this message translates to:
  /// **'REQUIREMENTS'**
  String get sidebarSectionRequirements;

  /// Sidebar string: sidebarTooltipAllRequirements
  ///
  /// In en, this message translates to:
  /// **'All requirements'**
  String get sidebarTooltipAllRequirements;

  /// Sidebar string: sidebarTooltipOpenRequirement
  ///
  /// In en, this message translates to:
  /// **'Open a requirement'**
  String get sidebarTooltipOpenRequirement;

  /// Sidebar string: sidebarRequirementsEmpty
  ///
  /// In en, this message translates to:
  /// **'None. They show up here when one project needs something from another.'**
  String get sidebarRequirementsEmpty;

  /// Workflow panel string: panelTitleInProgress
  ///
  /// In en, this message translates to:
  /// **'WORKFLOW IN PROGRESS'**
  String get panelTitleInProgress;

  /// Workflow panel string: panelNoWorkflowSelected
  ///
  /// In en, this message translates to:
  /// **'This project has no workflow selected.'**
  String get panelNoWorkflowSelected;

  /// Workflow panel string: panelProgressOf
  ///
  /// In en, this message translates to:
  /// **'{done} of {active}'**
  String panelProgressOf(int done, int active);

  /// Workflow panel string: panelReviewCycles
  ///
  /// In en, this message translates to:
  /// **'audits {done}'**
  String panelReviewCycles(int done);

  /// Workflow panel string: panelSectionSkills
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get panelSectionSkills;

  /// Workflow panel string: panelSectionRules
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get panelSectionRules;

  /// Workflow panel string: panelSectionKnowledge
  ///
  /// In en, this message translates to:
  /// **'Knowledge and documentation'**
  String get panelSectionKnowledge;

  /// Workflow panel string: panelAddRule
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get panelAddRule;

  /// Workflow panel string: panelAddKnowledge
  ///
  /// In en, this message translates to:
  /// **'Add knowledge'**
  String get panelAddKnowledge;

  /// Workflow panel string: panelAddToProject
  ///
  /// In en, this message translates to:
  /// **'Add to this project'**
  String get panelAddToProject;

  /// Workflow panel string: panelRemoveFromProject
  ///
  /// In en, this message translates to:
  /// **'Remove from this project'**
  String get panelRemoveFromProject;

  /// Workflow panel string: panelRequiredByWorkflow
  ///
  /// In en, this message translates to:
  /// **'Required by the workflow'**
  String get panelRequiredByWorkflow;

  /// Workflow panel string: panelMissingBlocksPreflight
  ///
  /// In en, this message translates to:
  /// **'Missing: blocks the preflight'**
  String get panelMissingBlocksPreflight;

  /// Workflow panel string: panelActivateOptional
  ///
  /// In en, this message translates to:
  /// **'Activate this optional capability'**
  String get panelActivateOptional;

  /// Workflow panel string: panelChangeDefaultRole
  ///
  /// In en, this message translates to:
  /// **'Change the workflow default role'**
  String get panelChangeDefaultRole;

  /// Workflow panel string: panelApproveAndContinue
  ///
  /// In en, this message translates to:
  /// **'Approve and continue'**
  String get panelApproveAndContinue;

  /// Workflow panel string: panelNoAgentForRole
  ///
  /// In en, this message translates to:
  /// **'no agent for {role}'**
  String panelNoAgentForRole(Object role);

  /// Workflow panel string: panelConsultedTo
  ///
  /// In en, this message translates to:
  /// **'consulted {names}'**
  String panelConsultedTo(Object names);

  /// Workflow panel string: panelCoverageMatrix
  ///
  /// In en, this message translates to:
  /// **'matrix {resolved}/{total}'**
  String panelCoverageMatrix(int resolved, int total);

  /// Workflow panel string: panelChangeSharedDefault
  ///
  /// In en, this message translates to:
  /// **'Change the shared default'**
  String get panelChangeSharedDefault;

  /// Workflow panel string: panelUseDefaultRole
  ///
  /// In en, this message translates to:
  /// **'Use default ({role})'**
  String panelUseDefaultRole(Object role);

  /// Workflow panel string: panelStateDone
  ///
  /// In en, this message translates to:
  /// **'ready'**
  String get panelStateDone;

  /// Workflow panel string: panelStateCurrent
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get panelStateCurrent;

  /// Workflow panel string: panelStatePending
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get panelStatePending;

  /// Workflow panel string: panelStateBlocked
  ///
  /// In en, this message translates to:
  /// **'blocked'**
  String get panelStateBlocked;

  /// Workflow panel string: panelStateAvailable
  ///
  /// In en, this message translates to:
  /// **'available'**
  String get panelStateAvailable;

  /// Workflow panel string: panelStateNotRequired
  ///
  /// In en, this message translates to:
  /// **'not required'**
  String get panelStateNotRequired;

  /// Workflow panel string: panelExecutorNewSession
  ///
  /// In en, this message translates to:
  /// **'new session'**
  String get panelExecutorNewSession;

  /// Workflow panel string: panelExecutorResumeParent
  ///
  /// In en, this message translates to:
  /// **'resumes parent session'**
  String get panelExecutorResumeParent;

  /// Workflow panel string: panelExecutorSubagent
  ///
  /// In en, this message translates to:
  /// **'subagent / external fallback'**
  String get panelExecutorSubagent;

  /// Workflow panel string: panelExecutorManualApproval
  ///
  /// In en, this message translates to:
  /// **'requires manual approval'**
  String get panelExecutorManualApproval;

  /// Workflow panel string: nodeKindTriage
  ///
  /// In en, this message translates to:
  /// **'Triage and contract'**
  String get nodeKindTriage;

  /// Workflow panel string: nodeKindImpact
  ///
  /// In en, this message translates to:
  /// **'End-to-end impact'**
  String get nodeKindImpact;

  /// Workflow panel string: nodeKindImplementation
  ///
  /// In en, this message translates to:
  /// **'Implementation'**
  String get nodeKindImplementation;

  /// Workflow panel string: nodeKindVerification
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get nodeKindVerification;

  /// Session map string: mapNodeYou
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get mapNodeYou;

  /// Session map string: mapNodeEnd
  ///
  /// In en, this message translates to:
  /// **'end'**
  String get mapNodeEnd;

  /// Session map string: mapChipConsultation
  ///
  /// In en, this message translates to:
  /// **'consultation'**
  String get mapChipConsultation;

  /// Session map string: mapChipSubagent
  ///
  /// In en, this message translates to:
  /// **'subagent'**
  String get mapChipSubagent;

  /// Session map string: mapCountEnter
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get mapCountEnter;

  /// Session map string: mapCalloutAsked
  ///
  /// In en, this message translates to:
  /// **'asked for'**
  String get mapCalloutAsked;

  /// Session map string: mapCalloutReturned
  ///
  /// In en, this message translates to:
  /// **'returned'**
  String get mapCalloutReturned;

  /// Session map string: mapCalloutCut
  ///
  /// In en, this message translates to:
  /// **'cut off'**
  String get mapCalloutCut;

  /// Session map string: mapCalloutAnswered
  ///
  /// In en, this message translates to:
  /// **'answered'**
  String get mapCalloutAnswered;

  /// Session map string: mapCalloutResolved
  ///
  /// In en, this message translates to:
  /// **'resolved'**
  String get mapCalloutResolved;

  /// Session map string: mapCalloutThinking
  ///
  /// In en, this message translates to:
  /// **'thinking'**
  String get mapCalloutThinking;

  /// Session map string: mapLegendOpensSubagent
  ///
  /// In en, this message translates to:
  /// **'opens a subagent'**
  String get mapLegendOpensSubagent;

  /// Session map string: mapLegendSubagentReturned
  ///
  /// In en, this message translates to:
  /// **'the subagent returned'**
  String get mapLegendSubagentReturned;

  /// Session map string: subagentPhaseWorking
  ///
  /// In en, this message translates to:
  /// **'working'**
  String get subagentPhaseWorking;

  /// Session map string: turnPhaseWorking
  ///
  /// In en, this message translates to:
  /// **'working…'**
  String get turnPhaseWorking;

  /// Map/phase string: mapLegendForward
  ///
  /// In en, this message translates to:
  /// **'advances one step'**
  String get mapLegendForward;

  /// Map/phase string: mapLegendBack
  ///
  /// In en, this message translates to:
  /// **'consults another node'**
  String get mapLegendBack;

  /// Map/phase string: mapLegendAnswer
  ///
  /// In en, this message translates to:
  /// **'answers that consultation'**
  String get mapLegendAnswer;

  /// Map/phase string: mapLegendSpawn
  ///
  /// In en, this message translates to:
  /// **'registered it'**
  String get mapLegendSpawn;

  /// Map/phase string: mapLegendFinish
  ///
  /// In en, this message translates to:
  /// **'final delivery'**
  String get mapLegendFinish;

  /// Map/phase string: mapLegendFailed
  ///
  /// In en, this message translates to:
  /// **'cut off'**
  String get mapLegendFailed;

  /// Map/phase string: mapLegendUntraveled
  ///
  /// In en, this message translates to:
  /// **'not travelled'**
  String get mapLegendUntraveled;

  /// Map/phase string: subagentPhaseThinking
  ///
  /// In en, this message translates to:
  /// **'thinking'**
  String get subagentPhaseThinking;

  /// Map/phase string: subagentPhaseWriting
  ///
  /// In en, this message translates to:
  /// **'writing'**
  String get subagentPhaseWriting;

  /// Map/phase string: subagentPhaseDone
  ///
  /// In en, this message translates to:
  /// **'finished'**
  String get subagentPhaseDone;

  /// Map/phase string: subagentPhaseFailed
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get subagentPhaseFailed;

  /// Map/phase string: turnPhaseThinking
  ///
  /// In en, this message translates to:
  /// **'thinking…'**
  String get turnPhaseThinking;

  /// Map/phase string: turnPhaseWriting
  ///
  /// In en, this message translates to:
  /// **'writing…'**
  String get turnPhaseWriting;

  /// Thread string: threadAdaptiveResolution
  ///
  /// In en, this message translates to:
  /// **'{workflow} · adaptive resolution'**
  String threadAdaptiveResolution(Object workflow);

  /// Thread string: threadBackToOwner
  ///
  /// In en, this message translates to:
  /// **'back to the owner'**
  String get threadBackToOwner;

  /// Thread string: threadNextNode
  ///
  /// In en, this message translates to:
  /// **'next {node}'**
  String threadNextNode(Object node);

  /// Thread string: threadConsultOf
  ///
  /// In en, this message translates to:
  /// **'consultation from {name}'**
  String threadConsultOf(Object name);

  /// Workflow panel dialog: panelAgentForNode
  ///
  /// In en, this message translates to:
  /// **'Agent for \"{title}\"'**
  String panelAgentForNode(Object title);

  /// Workflow panel dialog: panelOverrideScope
  ///
  /// In en, this message translates to:
  /// **'This override only affects #{project}. The node stores the concrete agent once the preflight passes.'**
  String panelOverrideScope(Object project);

  /// Workflow panel dialog: panelSharedChangeScope
  ///
  /// In en, this message translates to:
  /// **'This changes the workflow \"{workflow}\" in every project. Concrete overrides are preserved.'**
  String panelSharedChangeScope(Object workflow);

  /// No description provided for @subagentPhaseUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'result unconfirmed'**
  String get subagentPhaseUnconfirmed;

  /// No description provided for @sessionAwaitingOutput.
  ///
  /// In en, this message translates to:
  /// **'Awaiting provider output…'**
  String get sessionAwaitingOutput;

  /// No description provided for @sessionTurnOpen.
  ///
  /// In en, this message translates to:
  /// **'Turn open'**
  String get sessionTurnOpen;

  /// No description provided for @permissionGateTitle.
  ///
  /// In en, this message translates to:
  /// **'Asking permission to continue'**
  String get permissionGateTitle;

  /// No description provided for @permissionDeny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get permissionDeny;

  /// No description provided for @permissionAllowOnce.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get permissionAllowOnce;

  /// No description provided for @permissionAllowAlways.
  ///
  /// In en, this message translates to:
  /// **'Always allow'**
  String get permissionAllowAlways;

  /// No description provided for @settingCodex.
  ///
  /// In en, this message translates to:
  /// **'Codex'**
  String get settingCodex;

  /// No description provided for @descriptionCodexSettings.
  ///
  /// In en, this message translates to:
  /// **'Codex runs inside its sandbox and never asks on its own: what Claude Code decides with its permission prompts, Codex decides here, for all its turns.'**
  String get descriptionCodexSettings;

  /// No description provided for @codexAskPermission.
  ///
  /// In en, this message translates to:
  /// **'Ask before commands and edits'**
  String get codexAskPermission;

  /// No description provided for @codexAskPermissionHelp.
  ///
  /// In en, this message translates to:
  /// **'Keel shows the card (once, always or deny) and the turn waits for your answer.'**
  String get codexAskPermissionHelp;

  /// No description provided for @codexNetworkAccess.
  ///
  /// In en, this message translates to:
  /// **'Network inside the sandbox'**
  String get codexNetworkAccess;

  /// No description provided for @codexNetworkAccessHelp.
  ///
  /// In en, this message translates to:
  /// **'Without network, pub get, npm install or git push fail inside Codex.'**
  String get codexNetworkAccessHelp;

  /// No description provided for @codexFullDiskAccess.
  ///
  /// In en, this message translates to:
  /// **'Full disk access'**
  String get codexFullDiskAccess;

  /// No description provided for @codexFullDiskAccessHelp.
  ///
  /// In en, this message translates to:
  /// **'Lets it write outside the project folder. A chat can turn it on just for itself.'**
  String get codexFullDiskAccessHelp;

  /// No description provided for @keelApiRailTooltipOff.
  ///
  /// In en, this message translates to:
  /// **'Keel API — optional. Keel works fully on this machine; sign in to reach your own server.'**
  String get keelApiRailTooltipOff;

  /// No description provided for @keelApiRailTooltipConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to {host} as {username}'**
  String keelApiRailTooltipConnected(Object host, Object username);

  /// No description provided for @keelApiRailTooltipEnded.
  ///
  /// In en, this message translates to:
  /// **'Your Keel API session ended. Sign in again.'**
  String get keelApiRailTooltipEnded;

  /// No description provided for @keelApiPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Keel API'**
  String get keelApiPanelTitle;

  /// No description provided for @keelApiTabAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get keelApiTabAccount;

  /// No description provided for @keelApiTabNodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes'**
  String get keelApiTabNodes;

  /// No description provided for @keelApiTabTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get keelApiTabTasks;

  /// No description provided for @keelApiTabSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get keelApiTabSessions;

  /// No description provided for @keelApiIntro.
  ///
  /// In en, this message translates to:
  /// **'Keel works fully on this machine. Connecting it to your own Keel API is optional: it shows the nodes enrolled with it, lets you queue tasks for them and follow what they report.'**
  String get keelApiIntro;

  /// No description provided for @keelApiSignInFirst.
  ///
  /// In en, this message translates to:
  /// **'Sign in on the Account tab to see this.'**
  String get keelApiSignInFirst;

  /// No description provided for @keelApiRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get keelApiRefresh;

  /// No description provided for @keelApiServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get keelApiServerLabel;

  /// No description provided for @keelApiUsernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get keelApiUsernameLabel;

  /// No description provided for @keelApiPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get keelApiPasswordLabel;

  /// No description provided for @keelApiCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Authenticator code'**
  String get keelApiCodeLabel;

  /// No description provided for @keelApiSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get keelApiSignIn;

  /// No description provided for @keelApiSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get keelApiSignOut;

  /// No description provided for @keelApiSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {username}'**
  String keelApiSignedInAs(Object username);

  /// No description provided for @keelApiServerValue.
  ///
  /// In en, this message translates to:
  /// **'Server: {host}'**
  String keelApiServerValue(Object host);

  /// No description provided for @keelApiDeviceValue.
  ///
  /// In en, this message translates to:
  /// **'This machine: {device}'**
  String keelApiDeviceValue(Object device);

  /// No description provided for @keelApiCredentialsNote.
  ///
  /// In en, this message translates to:
  /// **'The password and the code are sent once and never stored. Only the session\'s refresh token is kept, in a file only your user can read.'**
  String get keelApiCredentialsNote;

  /// No description provided for @keelApiFailureNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your Keel API first.'**
  String get keelApiFailureNotSignedIn;

  /// No description provided for @keelApiFailureInvalidServer.
  ///
  /// In en, this message translates to:
  /// **'Write the full https:// address of your Keel API, without a path.'**
  String get keelApiFailureInvalidServer;

  /// No description provided for @keelApiFailureUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Wrong username, password or code, or the session ended. Sign in again.'**
  String get keelApiFailureUnauthorized;

  /// No description provided for @keelApiFailureForbidden.
  ///
  /// In en, this message translates to:
  /// **'This session cannot do that.'**
  String get keelApiFailureForbidden;

  /// No description provided for @keelApiFailureBadRequest.
  ///
  /// In en, this message translates to:
  /// **'The server refused the request.'**
  String get keelApiFailureBadRequest;

  /// No description provided for @keelApiFailureNotFound.
  ///
  /// In en, this message translates to:
  /// **'That no longer exists on the server.'**
  String get keelApiFailureNotFound;

  /// No description provided for @keelApiFailureConflict.
  ///
  /// In en, this message translates to:
  /// **'That conflicts with what the server already has.'**
  String get keelApiFailureConflict;

  /// No description provided for @keelApiFailureRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get keelApiFailureRateLimited;

  /// No description provided for @keelApiFailureServer.
  ///
  /// In en, this message translates to:
  /// **'The server could not answer. Try again in a moment.'**
  String get keelApiFailureServer;

  /// No description provided for @keelApiFailureNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check the address and your network.'**
  String get keelApiFailureNetwork;

  /// No description provided for @keelApiFailureUnexpected.
  ///
  /// In en, this message translates to:
  /// **'The server answered something Keel cannot read.'**
  String get keelApiFailureUnexpected;

  /// No description provided for @keelApiFailureNoOnlineNode.
  ///
  /// In en, this message translates to:
  /// **'No node is online to take it.'**
  String get keelApiFailureNoOnlineNode;

  /// No description provided for @keelApiFailureStalled.
  ///
  /// In en, this message translates to:
  /// **'No node took the request in a minute. Check that keel-server is running.'**
  String get keelApiFailureStalled;

  /// No description provided for @keelApiFailureNodeFailed.
  ///
  /// In en, this message translates to:
  /// **'The node could not complete it.'**
  String get keelApiFailureNodeFailed;

  /// No description provided for @keelApiFailureStorage.
  ///
  /// In en, this message translates to:
  /// **'This machine could not keep the session with owner-only permissions, so it was not kept.'**
  String get keelApiFailureStorage;

  /// No description provided for @keelApiNodesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No node has enrolled with this server yet.'**
  String get keelApiNodesEmpty;

  /// No description provided for @keelApiNodeOnline.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get keelApiNodeOnline;

  /// No description provided for @keelApiNodeOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get keelApiNodeOffline;

  /// No description provided for @keelApiNodeLastSeen.
  ///
  /// In en, this message translates to:
  /// **'last seen {when}'**
  String keelApiNodeLastSeen(Object when);

  /// No description provided for @keelApiNodeChat.
  ///
  /// In en, this message translates to:
  /// **'Chat with its Keel AI'**
  String get keelApiNodeChat;

  /// No description provided for @keelApiTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks here.'**
  String get keelApiTasksEmpty;

  /// No description provided for @keelApiNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get keelApiNewTask;

  /// No description provided for @keelApiFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get keelApiFilterAll;

  /// No description provided for @keelApiStatusTodo.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get keelApiStatusTodo;

  /// No description provided for @keelApiStatusEvaluating.
  ///
  /// In en, this message translates to:
  /// **'Evaluating'**
  String get keelApiStatusEvaluating;

  /// No description provided for @keelApiStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get keelApiStatusInProgress;

  /// No description provided for @keelApiStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get keelApiStatusPaused;

  /// No description provided for @keelApiStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get keelApiStatusDone;

  /// No description provided for @keelApiStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get keelApiStatusCancelled;

  /// No description provided for @keelApiCancelTask.
  ///
  /// In en, this message translates to:
  /// **'Cancel task'**
  String get keelApiCancelTask;

  /// No description provided for @keelApiAnyNode.
  ///
  /// In en, this message translates to:
  /// **'any node'**
  String get keelApiAnyNode;

  /// No description provided for @keelApiTaskTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get keelApiTaskTypeLabel;

  /// No description provided for @keelApiTaskTypeHint.
  ///
  /// In en, this message translates to:
  /// **'for example scan_tickets or deploy.run'**
  String get keelApiTaskTypeHint;

  /// No description provided for @keelApiTaskNodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get keelApiTaskNodeLabel;

  /// No description provided for @keelApiTaskNoOnlineNodes.
  ///
  /// In en, this message translates to:
  /// **'No node is online right now. A task can only go to a node that is online.'**
  String get keelApiTaskNoOnlineNodes;

  /// No description provided for @keelApiTaskProjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Project (optional)'**
  String get keelApiTaskProjectLabel;

  /// No description provided for @keelApiTaskPayloadLabel.
  ///
  /// In en, this message translates to:
  /// **'Payload (JSON)'**
  String get keelApiTaskPayloadLabel;

  /// No description provided for @keelApiTaskCreate.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get keelApiTaskCreate;

  /// No description provided for @keelApiDraftMissingType.
  ///
  /// In en, this message translates to:
  /// **'Write the task type.'**
  String get keelApiDraftMissingType;

  /// No description provided for @keelApiDraftPayloadNotObject.
  ///
  /// In en, this message translates to:
  /// **'The payload has to be a JSON object.'**
  String get keelApiDraftPayloadNotObject;

  /// No description provided for @keelApiDraftNodeNotOnline.
  ///
  /// In en, this message translates to:
  /// **'Choose a node that is online.'**
  String get keelApiDraftNodeNotOnline;

  /// No description provided for @keelApiTaskSummary.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get keelApiTaskSummary;

  /// No description provided for @keelApiTaskError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get keelApiTaskError;

  /// No description provided for @keelApiTaskEvents.
  ///
  /// In en, this message translates to:
  /// **'What the node reported'**
  String get keelApiTaskEvents;

  /// No description provided for @keelApiTaskNoEvents.
  ///
  /// In en, this message translates to:
  /// **'The node has not reported anything yet.'**
  String get keelApiTaskNoEvents;

  /// No description provided for @keelApiEventMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get keelApiEventMessage;

  /// No description provided for @keelApiEventYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get keelApiEventYou;

  /// No description provided for @keelApiEventStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get keelApiEventStep;

  /// No description provided for @keelApiEventDecisionOpened.
  ///
  /// In en, this message translates to:
  /// **'Approval requested'**
  String get keelApiEventDecisionOpened;

  /// No description provided for @keelApiEventDecisionAnswered.
  ///
  /// In en, this message translates to:
  /// **'Approval answered'**
  String get keelApiEventDecisionAnswered;

  /// No description provided for @keelApiEventActionApplied.
  ///
  /// In en, this message translates to:
  /// **'Change applied'**
  String get keelApiEventActionApplied;

  /// No description provided for @keelApiEventActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Change failed'**
  String get keelApiEventActionFailed;

  /// No description provided for @keelApiSessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No node is reporting anything right now.'**
  String get keelApiSessionsEmpty;

  /// No description provided for @keelApiGroupWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting on you'**
  String get keelApiGroupWaiting;

  /// No description provided for @keelApiGroupActive.
  ///
  /// In en, this message translates to:
  /// **'Active sessions'**
  String get keelApiGroupActive;

  /// No description provided for @keelApiGroupWork.
  ///
  /// In en, this message translates to:
  /// **'Deploys, jobs and other work'**
  String get keelApiGroupWork;

  /// No description provided for @keelApiGroupFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished or failed'**
  String get keelApiGroupFinished;

  /// No description provided for @keelApiKindSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get keelApiKindSession;

  /// No description provided for @keelApiKindKeelAi.
  ///
  /// In en, this message translates to:
  /// **'Keel AI'**
  String get keelApiKindKeelAi;

  /// No description provided for @keelApiKindLaunch.
  ///
  /// In en, this message translates to:
  /// **'Launch'**
  String get keelApiKindLaunch;

  /// No description provided for @keelApiKindDeploy.
  ///
  /// In en, this message translates to:
  /// **'Deploy'**
  String get keelApiKindDeploy;

  /// No description provided for @keelApiKindJob.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get keelApiKindJob;

  /// No description provided for @keelApiKindTool.
  ///
  /// In en, this message translates to:
  /// **'Tool'**
  String get keelApiKindTool;

  /// No description provided for @keelApiKindClone.
  ///
  /// In en, this message translates to:
  /// **'Clone'**
  String get keelApiKindClone;

  /// No description provided for @keelApiKindWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get keelApiKindWork;

  /// No description provided for @keelApiAutoApprove.
  ///
  /// In en, this message translates to:
  /// **'approves by itself'**
  String get keelApiAutoApprove;

  /// No description provided for @keelApiChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Keel AI on {node}'**
  String keelApiChatTitle(Object node);

  /// No description provided for @keelApiChatNoServer.
  ///
  /// In en, this message translates to:
  /// **'No keel-server is online. You can write when one comes back.'**
  String get keelApiChatNoServer;

  /// No description provided for @keelApiChatServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get keelApiChatServerLabel;

  /// No description provided for @keelApiChatNew.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get keelApiChatNew;

  /// No description provided for @keelApiChatHint.
  ///
  /// In en, this message translates to:
  /// **'Write to Keel AI on the server'**
  String get keelApiChatHint;

  /// No description provided for @keelApiChatAnswering.
  ///
  /// In en, this message translates to:
  /// **'Keel AI is answering…'**
  String get keelApiChatAnswering;

  /// No description provided for @keelApiChatStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get keelApiChatStop;

  /// No description provided for @keelApiChatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get keelApiChatSend;

  /// No description provided for @keelApiChatEmpty.
  ///
  /// In en, this message translates to:
  /// **'This conversation runs on the server\'s Keel AI, not on this machine.'**
  String get keelApiChatEmpty;

  /// No description provided for @keelApiOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get keelApiOpenTask;

  /// No description provided for @keelThisPcTitle.
  ///
  /// In en, this message translates to:
  /// **'This PC as a node'**
  String get keelThisPcTitle;

  /// No description provided for @keelThisPcIntro.
  ///
  /// In en, this message translates to:
  /// **'Connected as a node, this PC takes work from your Keel API (sessions in its projects, messages, answers) and reports what they do. Its token is kept in a file only your user can read.'**
  String get keelThisPcIntro;

  /// No description provided for @keelThisPcConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect this PC as a node'**
  String get keelThisPcConnect;

  /// No description provided for @keelThisPcDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get keelThisPcDisconnect;

  /// No description provided for @keelThisPcStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get keelThisPcStatusOff;

  /// No description provided for @keelThisPcStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get keelThisPcStatusConnecting;

  /// No description provided for @keelThisPcStatusOn.
  ///
  /// In en, this message translates to:
  /// **'Connected as a node'**
  String get keelThisPcStatusOn;

  /// No description provided for @keelThisPcStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Enrolled, but not running'**
  String get keelThisPcStatusFailed;

  /// No description provided for @keelThisPcStatusDisconnecting.
  ///
  /// In en, this message translates to:
  /// **'Disconnecting…'**
  String get keelThisPcStatusDisconnecting;

  /// No description provided for @keelThisPcNodeId.
  ///
  /// In en, this message translates to:
  /// **'Node: {id}'**
  String keelThisPcNodeId(Object id);

  /// No description provided for @keelThisPcLastPoll.
  ///
  /// In en, this message translates to:
  /// **'Last task check: {result}'**
  String keelThisPcLastPoll(Object result);

  /// No description provided for @keelThisPcLastReport.
  ///
  /// In en, this message translates to:
  /// **'Last status report: {result}'**
  String keelThisPcLastReport(Object result);

  /// No description provided for @keelThisPcNotYet.
  ///
  /// In en, this message translates to:
  /// **'not yet'**
  String get keelThisPcNotYet;

  /// No description provided for @keelThisPcTasksTaken.
  ///
  /// In en, this message translates to:
  /// **'Tasks taken: {count}'**
  String keelThisPcTasksTaken(Object count);

  /// No description provided for @keelThisPcKeelAiOn.
  ///
  /// In en, this message translates to:
  /// **'Keel AI: on — chat with it from the Keel app'**
  String get keelThisPcKeelAiOn;

  /// No description provided for @keelThisPcKeelAiOff.
  ///
  /// In en, this message translates to:
  /// **'Keel AI: not running on this PC'**
  String get keelThisPcKeelAiOff;

  /// No description provided for @keelThisPcAutoApprove.
  ///
  /// In en, this message translates to:
  /// **'Sessions with Accept all'**
  String get keelThisPcAutoApprove;

  /// No description provided for @keelThisPcRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get keelThisPcRecent;

  /// No description provided for @keelThisPcProblemTokenNotStored.
  ///
  /// In en, this message translates to:
  /// **'This machine could not keep the node\'s token with permissions for your user only, so this PC was not connected.'**
  String get keelThisPcProblemTokenNotStored;

  /// No description provided for @keelThisPcProblemNotStarted.
  ///
  /// In en, this message translates to:
  /// **'The node is enrolled but could not start on this PC. Disconnect it and connect it again.'**
  String get keelThisPcProblemNotStarted;

  /// No description provided for @keelThisPcProblemUnlinkNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'This PC stopped taking tasks, but the server did not confirm it removed the node.'**
  String get keelThisPcProblemUnlinkNotConfirmed;

  /// No description provided for @keelThisPcPairOpen.
  ///
  /// In en, this message translates to:
  /// **'Connect with a code'**
  String get keelThisPcPairOpen;

  /// No description provided for @keelThisPcPairTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect with a code'**
  String get keelThisPcPairTitle;

  /// No description provided for @keelThisPcPairIntro.
  ///
  /// In en, this message translates to:
  /// **'In the Keel app, open «Conectar otro nodo» › «Mac o PC» and type here the code it shows you. It expires in ten minutes and works once. This PC does not need to be signed in.'**
  String get keelThisPcPairIntro;

  /// No description provided for @keelThisPcPairCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get keelThisPcPairCodeLabel;

  /// No description provided for @keelThisPcPairSubmit.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get keelThisPcPairSubmit;

  /// No description provided for @keelThisPcProblemPairingCodeMalformed.
  ///
  /// In en, this message translates to:
  /// **'Type the six digits of the code the Keel app shows.'**
  String get keelThisPcProblemPairingCodeMalformed;

  /// No description provided for @keelThisPcProblemPairingCodeRefused.
  ///
  /// In en, this message translates to:
  /// **'The code is not valid or has expired. Ask the Keel app for a new one.'**
  String get keelThisPcProblemPairingCodeRefused;

  /// No description provided for @settingLaya.
  ///
  /// In en, this message translates to:
  /// **'Laya'**
  String get settingLaya;

  /// No description provided for @descriptionLayaSettings.
  ///
  /// In en, this message translates to:
  /// **'Your Laya decision engine (secrets LAYA_URL and LAYA_API_KEY). You can always use it from the app.'**
  String get descriptionLayaSettings;

  /// No description provided for @layaForAgents.
  ///
  /// In en, this message translates to:
  /// **'Laya for agents'**
  String get layaForAgents;

  /// No description provided for @layaForAgentsHelp.
  ///
  /// In en, this message translates to:
  /// **'Agents get the ask_laya tool to validate concrete, closed questions. Off: only you use it.'**
  String get layaForAgentsHelp;

  /// No description provided for @settingRea.
  ///
  /// In en, this message translates to:
  /// **'REA'**
  String get settingRea;

  /// No description provided for @descriptionReaSettings.
  ///
  /// In en, this message translates to:
  /// **'The REA analyzer (reverse engineering, captures and fidelity checks). It runs commands and writes, so agents only get it when you turn it on.'**
  String get descriptionReaSettings;

  /// No description provided for @reaForAgents.
  ///
  /// In en, this message translates to:
  /// **'REA for agents'**
  String get reaForAgents;

  /// No description provided for @reaForAgentsHelp.
  ///
  /// In en, this message translates to:
  /// **'On: the rea workflow\'s steps and the agents assigned the rea MCP get it. Off: no turn has it.'**
  String get reaForAgentsHelp;

  /// dockToolKeelAi
  ///
  /// In en, this message translates to:
  /// **'Keel AI  ⌘⇧A'**
  String get dockToolKeelAi;

  /// dockToolFlow
  ///
  /// In en, this message translates to:
  /// **'Flow status  ⌘⇧F'**
  String get dockToolFlow;

  /// dockKeelAiTitle
  ///
  /// In en, this message translates to:
  /// **'Keel AI'**
  String get dockKeelAiTitle;

  /// dockFlowTitle
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get dockFlowTitle;

  /// dockConversations
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get dockConversations;

  /// Tooltip and confirmation title for deleting a Keel AI conversation from the history menu
  ///
  /// In en, this message translates to:
  /// **'Delete conversation'**
  String get conversationDelete;

  /// Body of the confirmation before deleting a Keel AI conversation
  ///
  /// In en, this message translates to:
  /// **'\"{label}\" and all its messages will be deleted. This can\'t be undone.'**
  String conversationDeleteConfirmation(String label);

  /// dockOpenWindow
  ///
  /// In en, this message translates to:
  /// **'Open in its own window'**
  String get dockOpenWindow;

  /// dockContextTooltip
  ///
  /// In en, this message translates to:
  /// **'What Keel AI is looking at; remove it to ask without context'**
  String get dockContextTooltip;

  /// dockRemoveContext
  ///
  /// In en, this message translates to:
  /// **'Remove context'**
  String get dockRemoveContext;

  /// dockFlowPickSession
  ///
  /// In en, this message translates to:
  /// **'Switch session'**
  String get dockFlowPickSession;

  /// dockNeedsPermission
  ///
  /// In en, this message translates to:
  /// **'Needs you · permission'**
  String get dockNeedsPermission;

  /// dockNeedsDecision
  ///
  /// In en, this message translates to:
  /// **'Needs you · decision (answer in the chat)'**
  String get dockNeedsDecision;

  /// dockNeedsApproval
  ///
  /// In en, this message translates to:
  /// **'Needs you · approval'**
  String get dockNeedsApproval;

  /// dockNeedsPlan
  ///
  /// In en, this message translates to:
  /// **'Needs you · plan ready'**
  String get dockNeedsPlan;

  /// dockPlanReady
  ///
  /// In en, this message translates to:
  /// **'The plan is ready to implement.'**
  String get dockPlanReady;

  /// dockAllowOnce
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get dockAllowOnce;

  /// dockAllowSession
  ///
  /// In en, this message translates to:
  /// **'Always for this session'**
  String get dockAllowSession;

  /// dockDeny
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get dockDeny;

  /// dockImplementPlan
  ///
  /// In en, this message translates to:
  /// **'Implement'**
  String get dockImplementPlan;

  /// dockKeepPlanning
  ///
  /// In en, this message translates to:
  /// **'Keep planning'**
  String get dockKeepPlanning;

  /// dockFlowEmptyTitle
  ///
  /// In en, this message translates to:
  /// **'This session isn’t running a workflow'**
  String get dockFlowEmptyTitle;

  /// dockFlowEmptyBody
  ///
  /// In en, this message translates to:
  /// **'Agents answer in the thread one by one. Pick a workflow from the session composer to plan, implement, audit and deliver with a step per agent.'**
  String get dockFlowEmptyBody;

  /// dockFlowNoSessionTitle
  ///
  /// In en, this message translates to:
  /// **'No session open'**
  String get dockFlowNoSessionTitle;

  /// dockFlowNoSessionBody
  ///
  /// In en, this message translates to:
  /// **'Open a project session to see how its flow is going.'**
  String get dockFlowNoSessionBody;

  /// dockFlowStepsOf
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} steps'**
  String dockFlowStepsOf(int done, int total);

  /// dockFlowRunning
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get dockFlowRunning;

  /// dockFlowWaiting
  ///
  /// In en, this message translates to:
  /// **'waiting for you'**
  String get dockFlowWaiting;

  /// dockFlowIdle
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get dockFlowIdle;

  /// dockFlowFinished
  ///
  /// In en, this message translates to:
  /// **'finished'**
  String get dockFlowFinished;

  /// dockFlowSpent
  ///
  /// In en, this message translates to:
  /// **'{amount} spent'**
  String dockFlowSpent(String amount);

  /// dockFlowAudits
  ///
  /// In en, this message translates to:
  /// **'{count} audits'**
  String dockFlowAudits(int count);

  /// dockFlowRecoveries
  ///
  /// In en, this message translates to:
  /// **'{count} recoveries'**
  String dockFlowRecoveries(int count);

  /// dockFlowActivate
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get dockFlowActivate;

  /// dockFlowStepOptions
  ///
  /// In en, this message translates to:
  /// **'Step options'**
  String get dockFlowStepOptions;

  /// dockFlowChangeAgent
  ///
  /// In en, this message translates to:
  /// **'Change this step\'s agent'**
  String get dockFlowChangeAgent;

  /// dockFlowTuneModel
  ///
  /// In en, this message translates to:
  /// **'Tune model and effort'**
  String get dockFlowTuneModel;

  /// dockFlowRecovering
  ///
  /// In en, this message translates to:
  /// **'recovering'**
  String get dockFlowRecovering;

  /// dockFlowSkills
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get dockFlowSkills;

  /// dockFlowRules
  ///
  /// In en, this message translates to:
  /// **'Rules on this session'**
  String get dockFlowRules;

  /// dockFlowKnowledge
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get dockFlowKnowledge;

  /// dockFlowPreflightBlocked
  ///
  /// In en, this message translates to:
  /// **'Preflight blocked: {reason}'**
  String dockFlowPreflightBlocked(String reason);

  /// dockFlowUseDefaultRole
  ///
  /// In en, this message translates to:
  /// **'Use the default ({role})'**
  String dockFlowUseDefaultRole(String role);

  /// sidebarAddSession
  ///
  /// In en, this message translates to:
  /// **'+ New session'**
  String get sidebarAddSession;

  /// sidebarCount
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String sidebarCount(int count);

  /// sidebarGroupEmpty
  ///
  /// In en, this message translates to:
  /// **'Empty: drag a project here, or right-click a project › Move to this group.'**
  String get sidebarGroupEmpty;

  /// sidebarGroupNameHint
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get sidebarGroupNameHint;

  /// sidebarGroups
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get sidebarGroups;

  /// sidebarGroupTooltip
  ///
  /// In en, this message translates to:
  /// **'Click: fold · double-click: rename · right-click: more options'**
  String get sidebarGroupTooltip;

  /// sidebarLooseAgents
  ///
  /// In en, this message translates to:
  /// **'Loose agents'**
  String get sidebarLooseAgents;

  /// sidebarMenuClose
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sidebarMenuClose;

  /// sidebarMenuDelete
  ///
  /// In en, this message translates to:
  /// **'Delete…'**
  String get sidebarMenuDelete;

  /// sidebarMenuDeleteLocked
  ///
  /// In en, this message translates to:
  /// **'Delete (locked in the catalog)'**
  String get sidebarMenuDeleteLocked;

  /// sidebarMenuEdit
  ///
  /// In en, this message translates to:
  /// **'Edit…'**
  String get sidebarMenuEdit;

  /// sidebarMenuMoveTo
  ///
  /// In en, this message translates to:
  /// **'Move to “{group}”'**
  String sidebarMenuMoveTo(String group);

  /// sidebarMenuNewGroupWith
  ///
  /// In en, this message translates to:
  /// **'New group with this project'**
  String get sidebarMenuNewGroupWith;

  /// sidebarMenuOpen
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get sidebarMenuOpen;

  /// sidebarMenuRemoveGroup
  ///
  /// In en, this message translates to:
  /// **'Remove the group (projects stay loose)'**
  String get sidebarMenuRemoveGroup;

  /// sidebarMenuRename
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get sidebarMenuRename;

  /// sidebarMenuUngroupFrom
  ///
  /// In en, this message translates to:
  /// **'Take out of “{group}”'**
  String sidebarMenuUngroupFrom(String group);

  /// sidebarMoreProjects
  ///
  /// In en, this message translates to:
  /// **'+ {count} more'**
  String sidebarMoreProjects(int count);

  /// sidebarPlanProgress
  ///
  /// In en, this message translates to:
  /// **'{done}/{total}'**
  String sidebarPlanProgress(int done, int total);

  /// sidebarRunningNow
  ///
  /// In en, this message translates to:
  /// **'Running now · {count}'**
  String sidebarRunningNow(int count);

  /// sidebarRunningSessionTooltip
  ///
  /// In en, this message translates to:
  /// **'{project} · {session}'**
  String sidebarRunningSessionTooltip(String project, String session);

  /// sidebarSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get sidebarSearchHint;

  /// sidebarSearchNoMatches
  ///
  /// In en, this message translates to:
  /// **'No project or session matches.'**
  String get sidebarSearchNoMatches;

  /// sidebarSearchShortcut
  ///
  /// In en, this message translates to:
  /// **'⌘K'**
  String get sidebarSearchShortcut;

  /// sidebarTabBoards
  ///
  /// In en, this message translates to:
  /// **'Boards {count}'**
  String sidebarTabBoards(int count);

  /// sidebarTabSessions
  ///
  /// In en, this message translates to:
  /// **'Sessions {count}'**
  String sidebarTabSessions(int count);

  /// sidebarTabStatusPercent
  ///
  /// In en, this message translates to:
  /// **'Status {percent}%'**
  String sidebarTabStatusPercent(int percent);

  /// sidebarTabStatusProblems
  ///
  /// In en, this message translates to:
  /// **'Status {count}'**
  String sidebarTabStatusProblems(int count);

  /// sidebarTooltipNewGroup
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get sidebarTooltipNewGroup;

  /// sidebarTooltipStatusProblems
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 check failed} other{{count} checks failed}}'**
  String sidebarTooltipStatusProblems(int count);

  /// usageCredits
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get usageCredits;

  /// usageInUse
  ///
  /// In en, this message translates to:
  /// **'in use'**
  String get usageInUse;

  /// usageKeyLimit
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get usageKeyLimit;

  /// usageNoAccounts
  ///
  /// In en, this message translates to:
  /// **'No account with usage yet'**
  String get usageNoAccounts;

  /// usageNoDataSince
  ///
  /// In en, this message translates to:
  /// **'no data since {time}'**
  String usageNoDataSince(String time);

  /// usageReading
  ///
  /// In en, this message translates to:
  /// **'Reading accounts…'**
  String get usageReading;

  /// usageResets
  ///
  /// In en, this message translates to:
  /// **'resets {times}'**
  String usageResets(String times);

  /// usageSession
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get usageSession;

  /// usageSpent
  ///
  /// In en, this message translates to:
  /// **'{used}/{limit}'**
  String usageSpent(String used, String limit);

  /// usageTitle
  ///
  /// In en, this message translates to:
  /// **'Plan usage'**
  String get usageTitle;

  /// usageTooltipOpenMachine
  ///
  /// In en, this message translates to:
  /// **'Open Machine to switch accounts'**
  String get usageTooltipOpenMachine;

  /// usageUntil
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String usageUntil(String time);

  /// usageWeek
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get usageWeek;

  /// chatThoughtFor
  ///
  /// In en, this message translates to:
  /// **'Thought for {n} s'**
  String chatThoughtFor(int n);

  /// chatReasoning
  ///
  /// In en, this message translates to:
  /// **'Reasoning'**
  String get chatReasoning;

  /// chatThinking
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get chatThinking;

  /// chatLiveElapsed
  ///
  /// In en, this message translates to:
  /// **'{status} {seconds} s'**
  String chatLiveElapsed(String status, int seconds);

  /// chatLiveDetail
  ///
  /// In en, this message translates to:
  /// **'{elapsed} · {detail}'**
  String chatLiveDetail(String elapsed, String detail);

  /// chatCopy
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get chatCopy;

  /// chatCopied
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get chatCopied;

  /// chatRegenerate
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get chatRegenerate;

  /// chatRetry
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get chatRetry;

  /// chatDeleteMessage
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get chatDeleteMessage;

  /// chatAttach
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get chatAttach;

  /// chatTriggerAgent
  ///
  /// In en, this message translates to:
  /// **'@ agent'**
  String get chatTriggerAgent;

  /// chatTriggerDirectory
  ///
  /// In en, this message translates to:
  /// **'/ directory'**
  String get chatTriggerDirectory;

  /// chatTriggerSkill
  ///
  /// In en, this message translates to:
  /// **'\$ skill'**
  String get chatTriggerSkill;

  /// chatModelEffort
  ///
  /// In en, this message translates to:
  /// **'{model} · {effort}'**
  String chatModelEffort(String model, String effort);

  /// No description provided for @keelAiDefaults.
  ///
  /// In en, this message translates to:
  /// **'Keel AI defaults'**
  String get keelAiDefaults;

  /// No description provided for @keelAiDefaultsDescription.
  ///
  /// In en, this message translates to:
  /// **'Used for new Keel AI conversations.'**
  String get keelAiDefaultsDescription;

  /// No description provided for @keelAiDefaultsNoProviders.
  ///
  /// In en, this message translates to:
  /// **'No installed provider or configured API key was found.'**
  String get keelAiDefaultsNoProviders;

  /// No description provided for @keelAiDefaultsNoModels.
  ///
  /// In en, this message translates to:
  /// **'This provider did not list any models.'**
  String get keelAiDefaultsNoModels;

  /// No description provided for @keelAiDefaultsAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get keelAiDefaultsAutomatic;

  /// chatModelAndEffortTooltip
  ///
  /// In en, this message translates to:
  /// **'Model and effort'**
  String get chatModelAndEffortTooltip;

  /// chatProvider
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get chatProvider;

  /// chatModel
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get chatModel;

  /// chatEffort
  ///
  /// In en, this message translates to:
  /// **'Effort'**
  String get chatEffort;

  /// chatAskAnything
  ///
  /// In en, this message translates to:
  /// **'Ask anything'**
  String get chatAskAnything;

  /// chatEmptyTitle
  ///
  /// In en, this message translates to:
  /// **'What do you want to change?'**
  String get chatEmptyTitle;

  /// chatEmptyContext
  ///
  /// In en, this message translates to:
  /// **'You are talking to {agent}.'**
  String chatEmptyContext(String agent);

  /// chatEmptySuggestionExplain
  ///
  /// In en, this message translates to:
  /// **'Explain what this project does'**
  String get chatEmptySuggestionExplain;

  /// chatEmptySuggestionReview
  ///
  /// In en, this message translates to:
  /// **'Review the latest changes'**
  String get chatEmptySuggestionReview;

  /// chatEmptySuggestionNext
  ///
  /// In en, this message translates to:
  /// **'Propose the next step'**
  String get chatEmptySuggestionNext;

  /// chatOutcomeGo
  ///
  /// In en, this message translates to:
  /// **'GO'**
  String get chatOutcomeGo;

  /// chatOutcomeNoGo
  ///
  /// In en, this message translates to:
  /// **'NO-GO'**
  String get chatOutcomeNoGo;

  /// chatOutcomeDone
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get chatOutcomeDone;

  /// chatOutcomeFailed
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get chatOutcomeFailed;

  /// chatOutcomeBlocked
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get chatOutcomeBlocked;

  /// chatOutcomeNeedsUser
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get chatOutcomeNeedsUser;

  /// chatOutcomeNeedsPermission
  ///
  /// In en, this message translates to:
  /// **'Needs permission'**
  String get chatOutcomeNeedsPermission;

  /// chatOutcomeInProgress
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get chatOutcomeInProgress;

  /// chatStepResultLines
  ///
  /// In en, this message translates to:
  /// **'Step result · {n} lines ›'**
  String chatStepResultLines(int n);

  /// chatSessionPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Message #{project} · changes the course of the flow'**
  String chatSessionPlaceholder(String project);

  /// chatSessionHint
  ///
  /// In en, this message translates to:
  /// **'Recorded on the active step · ⌘L to switch to Keel AI'**
  String get chatSessionHint;

  /// chatCopyLink
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get chatCopyLink;

  /// chatLinkCopied
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get chatLinkCopied;

  /// chatFilterThread
  ///
  /// In en, this message translates to:
  /// **'Filter the thread'**
  String get chatFilterThread;

  /// chatOnBehalf
  ///
  /// In en, this message translates to:
  /// **'Keel AI · on your behalf'**
  String get chatOnBehalf;

  /// outcomePanelTitle
  ///
  /// In en, this message translates to:
  /// **'Step result'**
  String get outcomePanelTitle;

  /// outcomeSummary
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get outcomeSummary;

  /// outcomeQuestion
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get outcomeQuestion;

  /// outcomeFiles
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get outcomeFiles;

  /// outcomeArtifacts
  ///
  /// In en, this message translates to:
  /// **'Artifacts'**
  String get outcomeArtifacts;

  /// outcomeNext
  ///
  /// In en, this message translates to:
  /// **'Next: {step}'**
  String outcomeNext(String step);

  /// outcomeCopyBlock
  ///
  /// In en, this message translates to:
  /// **'Copy block'**
  String get outcomeCopyBlock;

  /// outcomeCopied
  ///
  /// In en, this message translates to:
  /// **'Block copied'**
  String get outcomeCopied;

  /// settingAppTextSize
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get settingAppTextSize;

  /// settingAppTextSizeHint
  ///
  /// In en, this message translates to:
  /// **'Enlarges the whole app from today’s size. ⌘+ and ⌘− change it too.'**
  String get settingAppTextSizeHint;

  /// textSizeNormal
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get textSizeNormal;

  /// textSizeLarge
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// textSizeLarger
  ///
  /// In en, this message translates to:
  /// **'Larger'**
  String get textSizeLarger;

  /// settingChatTextSize
  ///
  /// In en, this message translates to:
  /// **'Chat text size'**
  String get settingChatTextSize;

  /// dockToolAutomode
  ///
  /// In en, this message translates to:
  /// **'Automode: Linear and GitHub tickets'**
  String get dockToolAutomode;

  /// automodeTitle
  ///
  /// In en, this message translates to:
  /// **'Automode'**
  String get automodeTitle;

  /// automodeWaiting
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String automodeWaiting(int count);

  /// automodeRefresh
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get automodeRefresh;

  /// automodeAdd
  ///
  /// In en, this message translates to:
  /// **'Add watcher'**
  String get automodeAdd;

  /// automodeEmptyTitle
  ///
  /// In en, this message translates to:
  /// **'No watchers'**
  String get automodeEmptyTitle;

  /// automodeEmptyBody
  ///
  /// In en, this message translates to:
  /// **'Add a Linear or GitHub watcher: Keel brings the tickets assigned to you with the tags you choose and leaves them here waiting for «Start work». It only reads them.'**
  String get automodeEmptyBody;

  /// automodeSourceLinear
  ///
  /// In en, this message translates to:
  /// **'Linear'**
  String get automodeSourceLinear;

  /// automodeSourceGithub
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get automodeSourceGithub;

  /// Automode source: the TASKS/ folder of the chosen Keel project
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get automodeSourceTasks;

  /// automodeProject
  ///
  /// In en, this message translates to:
  /// **'Keel project to work them in'**
  String get automodeProject;

  /// automodeLinearProject
  ///
  /// In en, this message translates to:
  /// **'Linear team (none = all)'**
  String get automodeLinearProject;

  /// automodeGithubRepo
  ///
  /// In en, this message translates to:
  /// **'GitHub repo'**
  String get automodeGithubRepo;

  /// automodeLabels
  ///
  /// In en, this message translates to:
  /// **'Team or repo labels (none = all)'**
  String get automodeLabels;

  /// automodeAutoStart
  ///
  /// In en, this message translates to:
  /// **'Automatic: take tickets without waiting for your approval, within the maximum at a time'**
  String get automodeAutoStart;

  /// automodeAuto
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get automodeAuto;

  /// automodeSave
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get automodeSave;

  /// automodeCancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get automodeCancel;

  /// automodePause
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get automodePause;

  /// automodeResume
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get automodeResume;

  /// automodePaused
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get automodePaused;

  /// automodeRemove
  ///
  /// In en, this message translates to:
  /// **'Remove watcher'**
  String get automodeRemove;

  /// automodeStart
  ///
  /// In en, this message translates to:
  /// **'Start work'**
  String get automodeStart;

  /// automodeDismiss
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get automodeDismiss;

  /// automodeNoneWaiting
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting.'**
  String get automodeNoneWaiting;

  /// automodeStarted
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get automodeStarted;

  /// automodePolling
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get automodePolling;

  /// automodeLastPoll
  ///
  /// In en, this message translates to:
  /// **'Checks every 5 min · last {time}'**
  String automodeLastPoll(String time);

  /// automodeNeverPolled
  ///
  /// In en, this message translates to:
  /// **'Checks every 5 min'**
  String get automodeNeverPolled;

  /// automodeErrProject
  ///
  /// In en, this message translates to:
  /// **'Pick the Keel project to work them in.'**
  String get automodeErrProject;

  /// automodeErrRepo
  ///
  /// In en, this message translates to:
  /// **'Write the repo as owner/repo.'**
  String get automodeErrRepo;

  /// automodeSearchPick
  ///
  /// In en, this message translates to:
  /// **'Search and pick…'**
  String get automodeSearchPick;

  /// automodeWorking
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get automodeWorking;

  /// automodeQueued
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get automodeQueued;

  /// automodeUnqueue
  ///
  /// In en, this message translates to:
  /// **'Remove from queue'**
  String get automodeUnqueue;

  /// automodeStopped
  ///
  /// In en, this message translates to:
  /// **'Stopped, no PR detected'**
  String get automodeStopped;

  /// automodeRequeue
  ///
  /// In en, this message translates to:
  /// **'Back to queue'**
  String get automodeRequeue;

  /// automodeParallel
  ///
  /// In en, this message translates to:
  /// **'Working {working} of {max} at a time'**
  String automodeParallel(int working, int max);

  /// automodeParallelLess
  ///
  /// In en, this message translates to:
  /// **'Fewer tickets at a time'**
  String get automodeParallelLess;

  /// automodeParallelMore
  ///
  /// In en, this message translates to:
  /// **'More tickets at a time'**
  String get automodeParallelMore;

  /// automodeStates
  ///
  /// In en, this message translates to:
  /// **'Linear states (pick the team first)'**
  String get automodeStates;

  /// automodeAllOpenStates
  ///
  /// In en, this message translates to:
  /// **'All open'**
  String get automodeAllOpenStates;

  /// automodeEdit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get automodeEdit;

  /// automodeLabelsMatchAll
  ///
  /// In en, this message translates to:
  /// **'Must have every label (otherwise one is enough)'**
  String get automodeLabelsMatchAll;

  /// catalogFilterAll
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get catalogFilterAll;

  /// catalogFilterE2e
  ///
  /// In en, this message translates to:
  /// **'With e2e'**
  String get catalogFilterE2e;

  /// catalogFilterLocked
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get catalogFilterLocked;

  /// catalogCount
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total}'**
  String catalogCount(int shown, int total);

  /// catalogSteps
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step} other{{count} steps}}'**
  String catalogSteps(int count);

  /// catalogSkills
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 skill} other{{count} skills}}'**
  String catalogSkills(int count);

  /// catalogResponsible
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get catalogResponsible;

  /// catalogStepsLabel
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get catalogStepsLabel;

  /// catalogSkillsLabel
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get catalogSkillsLabel;

  /// catalogRulesLabel
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get catalogRulesLabel;

  /// catalogGatesLabel
  ///
  /// In en, this message translates to:
  /// **'Gates'**
  String get catalogGatesLabel;

  /// catalogNoResultsTitle
  ///
  /// In en, this message translates to:
  /// **'Nothing matches «{query}»'**
  String catalogNoResultsTitle(String query);

  /// catalogNoResultsBody
  ///
  /// In en, this message translates to:
  /// **'Searches the name, the description and what is assigned. Clear the search or change the filter.'**
  String get catalogNoResultsBody;

  /// catalogEmptyBody
  ///
  /// In en, this message translates to:
  /// **'Create the first one with +, or import a package.'**
  String get catalogEmptyBody;

  /// catalogLock
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get catalogLock;

  /// catalogUnlock
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get catalogUnlock;

  /// catalogSearchWorkflows
  ///
  /// In en, this message translates to:
  /// **'Search by name, skill or description'**
  String get catalogSearchWorkflows;

  /// workflowAnyMember
  ///
  /// In en, this message translates to:
  /// **'any member'**
  String get workflowAnyMember;

  /// workflowDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete workflow'**
  String get workflowDeleteTitle;

  /// workflowDeleteBody
  ///
  /// In en, this message translates to:
  /// **'The workflow «{name}» will be deleted and its assignments, default, overrides and session references cleaned up in every project. History and cases already built are kept.'**
  String workflowDeleteBody(String name);

  /// workflowKindGeneral
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get workflowKindGeneral;

  /// workflowKindBug
  ///
  /// In en, this message translates to:
  /// **'Bug'**
  String get workflowKindBug;

  /// workflowKindRoadmap
  ///
  /// In en, this message translates to:
  /// **'Task format'**
  String get workflowKindRoadmap;

  /// workflowGateAnalysis
  ///
  /// In en, this message translates to:
  /// **'Clean analysis'**
  String get workflowGateAnalysis;

  /// workflowGateFocusedTests
  ///
  /// In en, this message translates to:
  /// **'Focused tests'**
  String get workflowGateFocusedTests;

  /// workflowGateCompatibility
  ///
  /// In en, this message translates to:
  /// **'Compatibility'**
  String get workflowGateCompatibility;

  /// workflowGateRegression
  ///
  /// In en, this message translates to:
  /// **'Regression'**
  String get workflowGateRegression;

  /// agentSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search by name, role, skill or rule'**
  String get agentSearchHint;

  /// agentRuleCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rule} other{{count} rules}}'**
  String agentRuleCount(int count);

  /// agentRoleLabel
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get agentRoleLabel;

  /// agentModelLabel
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get agentModelLabel;

  /// agentModelEffort
  ///
  /// In en, this message translates to:
  /// **'{model} · {effort} effort'**
  String agentModelEffort(String model, String effort);

  /// skillSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search by name or description'**
  String get skillSearchHint;

  /// skillFilterAll
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get skillFilterAll;

  /// skillFilterGlobal
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get skillFilterGlobal;

  /// skillFilterUnused
  ///
  /// In en, this message translates to:
  /// **'Unused'**
  String get skillFilterUnused;

  /// skillFilterLocked
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get skillFilterLocked;

  /// skillAgentCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 agent} other{{count} agents}}'**
  String skillAgentCount(int count);

  /// skillWorkflowCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 workflow} other{{count} workflows}}'**
  String skillWorkflowCount(int count);

  /// skillUnused
  ///
  /// In en, this message translates to:
  /// **'unused'**
  String get skillUnused;

  /// skillGlobalTooltip
  ///
  /// In en, this message translates to:
  /// **'Global: every agent gets it'**
  String get skillGlobalTooltip;

  /// skillUsedByLabel
  ///
  /// In en, this message translates to:
  /// **'Used by'**
  String get skillUsedByLabel;

  /// skillInWorkflowsLabel
  ///
  /// In en, this message translates to:
  /// **'In workflows'**
  String get skillInWorkflowsLabel;

  /// skillDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete skill'**
  String get skillDeleteTitle;

  /// skillDeleteBody
  ///
  /// In en, this message translates to:
  /// **'The skill «{name}» will be deleted. Agents that had it assigned will stop receiving its instructions.'**
  String skillDeleteBody(String name);

  /// ruleSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search by name or content'**
  String get ruleSearchHint;

  /// ruleFilterAll
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ruleFilterAll;

  /// ruleFilterWithHook
  ///
  /// In en, this message translates to:
  /// **'With hook'**
  String get ruleFilterWithHook;

  /// ruleFilterLocked
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get ruleFilterLocked;

  /// ruleAgentCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 agent} other{{count} agents}}'**
  String ruleAgentCount(int count);

  /// ruleHook
  ///
  /// In en, this message translates to:
  /// **'hook'**
  String get ruleHook;

  /// ruleEnforcedByLabel
  ///
  /// In en, this message translates to:
  /// **'Enforced by'**
  String get ruleEnforcedByLabel;

  /// ruleEnforcedByHook
  ///
  /// In en, this message translates to:
  /// **'✓ hook {name}'**
  String ruleEnforcedByHook(String name);

  /// ruleHookWhere
  ///
  /// In en, this message translates to:
  /// **'({event} on {matcher})'**
  String ruleHookWhere(String event, String matcher);

  /// ruleHeldByLabel
  ///
  /// In en, this message translates to:
  /// **'Assigned to'**
  String get ruleHeldByLabel;

  /// ruleDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete rule'**
  String get ruleDeleteTitle;

  /// ruleDeleteBody
  ///
  /// In en, this message translates to:
  /// **'The rule «{name}» will be deleted. Agents that had it assigned will stop receiving its instructions.'**
  String ruleDeleteBody(String name);

  /// hookSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search by name, event or command'**
  String get hookSearchHint;

  /// hookFilterActive
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get hookFilterActive;

  /// hookFilterPaused
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get hookFilterPaused;

  /// hookFilterGlobal
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get hookFilterGlobal;

  /// hookOnMatcher
  ///
  /// In en, this message translates to:
  /// **'on {matcher}'**
  String hookOnMatcher(String matcher);

  /// hookOnlyClaude
  ///
  /// In en, this message translates to:
  /// **'Claude only'**
  String get hookOnlyClaude;

  /// hookPaused
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get hookPaused;

  /// hookEnforces
  ///
  /// In en, this message translates to:
  /// **'enforces {rules}'**
  String hookEnforces(String rules);

  /// hookAgentCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 agent} other{{count} agents}}'**
  String hookAgentCount(int count);

  /// hookProjectCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 project} other{{count} projects}}'**
  String hookProjectCount(int count);

  /// hookAgentsAndProjects
  ///
  /// In en, this message translates to:
  /// **'{agents} and {projects}'**
  String hookAgentsAndProjects(String agents, String projects);

  /// hookUnassigned
  ///
  /// In en, this message translates to:
  /// **'unassigned'**
  String get hookUnassigned;

  /// hookEventLabel
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get hookEventLabel;

  /// hookCommandLabel
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get hookCommandLabel;

  /// hookEnforcesLabel
  ///
  /// In en, this message translates to:
  /// **'Enforces'**
  String get hookEnforcesLabel;

  /// hookScopeLabel
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get hookScopeLabel;

  /// hookEventWhen
  ///
  /// In en, this message translates to:
  /// **'{event}, when the tool matches {matcher}'**
  String hookEventWhen(String event, String matcher);

  /// hookRunsTool
  ///
  /// In en, this message translates to:
  /// **'the tool {name}'**
  String hookRunsTool(String name);

  /// hookScopeGlobal
  ///
  /// In en, this message translates to:
  /// **'global (every agent)'**
  String get hookScopeGlobal;

  /// hookPause
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get hookPause;

  /// hookResume
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get hookResume;

  /// hookDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete hook'**
  String get hookDeleteTitle;

  /// hookDeleteBodyUnassigned
  ///
  /// In en, this message translates to:
  /// **'The hook «{name}» will be deleted. Nobody has it assigned.'**
  String hookDeleteBodyUnassigned(String name);

  /// hookDeleteBodyAssigned
  ///
  /// In en, this message translates to:
  /// **'The hook «{name}» will be deleted and removed from {attached}. What it was stopping can happen again.'**
  String hookDeleteBodyAssigned(String name, String attached);

  /// toolSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search by name or description'**
  String get toolSearchHint;

  /// toolFilterAll
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get toolFilterAll;

  /// toolFilterLocked
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get toolFilterLocked;

  /// toolRuntimeLabel
  ///
  /// In en, this message translates to:
  /// **'Runtime'**
  String get toolRuntimeLabel;

  /// toolCodeLabel
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get toolCodeLabel;

  /// toolSecretsLabel
  ///
  /// In en, this message translates to:
  /// **'Secrets'**
  String get toolSecretsLabel;

  /// toolUsedByLabel
  ///
  /// In en, this message translates to:
  /// **'Used by'**
  String get toolUsedByLabel;

  /// toolInHooksLabel
  ///
  /// In en, this message translates to:
  /// **'In hooks'**
  String get toolInHooksLabel;

  /// toolDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete tool'**
  String get toolDeleteTitle;

  /// toolDeleteBody
  ///
  /// In en, this message translates to:
  /// **'The tool «{name}» will be deleted. Agents that had it assigned will no longer be able to run it.'**
  String toolDeleteBody(String name);

  /// ruleHookEvent
  ///
  /// In en, this message translates to:
  /// **'({event})'**
  String ruleHookEvent(String event);

  /// ruleEmptyBody
  ///
  /// In en, this message translates to:
  /// **'Create the first one with +.'**
  String get ruleEmptyBody;

  /// toolEmptyBody
  ///
  /// In en, this message translates to:
  /// **'Create the first one with +.'**
  String get toolEmptyBody;

  /// elapsedNow
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get elapsedNow;

  /// elapsedMinutes
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String elapsedMinutes(int count);

  /// elapsedHours
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String elapsedHours(int count);

  /// elapsedDays
  ///
  /// In en, this message translates to:
  /// **'{count} d ago'**
  String elapsedDays(int count);

  /// mcpSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search integrations'**
  String get mcpSearchHint;

  /// mcpFilterAll
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get mcpFilterAll;

  /// mcpFilterInstalled
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get mcpFilterInstalled;

  /// mcpFilterAvailable
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get mcpFilterAvailable;

  /// mcpFilterFailing
  ///
  /// In en, this message translates to:
  /// **'Failing'**
  String get mcpFilterFailing;

  /// mcpCatalogDisclaimer
  ///
  /// In en, this message translates to:
  /// **'Catalog entries are a convenience, not a promise: third-party server commands and URLs change without notice. Each one links its official docs and everything stays editable; if one is outdated, paste the server\'s own config and that one wins.'**
  String get mcpCatalogDisclaimer;

  /// mcpPasteConfig
  ///
  /// In en, this message translates to:
  /// **'Paste config'**
  String get mcpPasteConfig;

  /// mcpRegisterByHand
  ///
  /// In en, this message translates to:
  /// **'Register by hand'**
  String get mcpRegisterByHand;

  /// mcpGroupInstalled
  ///
  /// In en, this message translates to:
  /// **'Installed · {count}'**
  String mcpGroupInstalled(int count);

  /// mcpGroupAvailable
  ///
  /// In en, this message translates to:
  /// **'Available · {category}'**
  String mcpGroupAvailable(String category);

  /// mcpNothingInstalled
  ///
  /// In en, this message translates to:
  /// **'None yet. Pick one below, or paste the config published by the server you want to use.'**
  String get mcpNothingInstalled;

  /// mcpUsers
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{not assigned to any agent} =1{1 agent} other{{count} agents}}'**
  String mcpUsers(int count);

  /// mcpProbing
  ///
  /// In en, this message translates to:
  /// **'testing…'**
  String get mcpProbing;

  /// mcpProbeNever
  ///
  /// In en, this message translates to:
  /// **'not tested'**
  String get mcpProbeNever;

  /// mcpProbeOk
  ///
  /// In en, this message translates to:
  /// **'answered {ago}'**
  String mcpProbeOk(String ago);

  /// mcpProbeFailed
  ///
  /// In en, this message translates to:
  /// **'not responding: {error}'**
  String mcpProbeFailed(String error);

  /// mcpProbeOkDetail
  ///
  /// In en, this message translates to:
  /// **'responds · {count, plural, =1{1 tool} other{{count} tools}} · {ago}'**
  String mcpProbeOkDetail(int count, String ago);

  /// mcpTransportLabel
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get mcpTransportLabel;

  /// mcpStatusLabel
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get mcpStatusLabel;

  /// mcpToolsLabel
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get mcpToolsLabel;

  /// mcpUsedByLabel
  ///
  /// In en, this message translates to:
  /// **'Used by'**
  String get mcpUsedByLabel;

  /// mcpCredentialsLabel
  ///
  /// In en, this message translates to:
  /// **'Credentials'**
  String get mcpCredentialsLabel;

  /// mcpConfigLabel
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get mcpConfigLabel;

  /// mcpDocsLabel
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get mcpDocsLabel;

  /// mcpAuthNone
  ///
  /// In en, this message translates to:
  /// **'no credential'**
  String get mcpAuthNone;

  /// mcpAuthToken
  ///
  /// In en, this message translates to:
  /// **'token'**
  String get mcpAuthToken;

  /// mcpAuthOauth
  ///
  /// In en, this message translates to:
  /// **'OAuth'**
  String get mcpAuthOauth;

  /// mcpAuthFile
  ///
  /// In en, this message translates to:
  /// **'authorize'**
  String get mcpAuthFile;

  /// mcpCategoryWork
  ///
  /// In en, this message translates to:
  /// **'Work and team'**
  String get mcpCategoryWork;

  /// mcpCategoryData
  ///
  /// In en, this message translates to:
  /// **'Data and cloud'**
  String get mcpCategoryData;

  /// mcpCategoryCode
  ///
  /// In en, this message translates to:
  /// **'Code and docs'**
  String get mcpCategoryCode;

  /// mcpCategoryBrowser
  ///
  /// In en, this message translates to:
  /// **'Browser and design'**
  String get mcpCategoryBrowser;

  /// secretsSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search secrets'**
  String get secretsSearchHint;

  /// secretsFilterPending
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get secretsFilterPending;

  /// secretsFilterProviders
  ///
  /// In en, this message translates to:
  /// **'LLM providers'**
  String get secretsFilterProviders;

  /// secretsGroupProviders
  ///
  /// In en, this message translates to:
  /// **'LLM providers'**
  String get secretsGroupProviders;

  /// secretsGroupOthers
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get secretsGroupOthers;

  /// secretsCount
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total}{pending, plural, =0{} =1{ · 1 pending} other{ · {pending} pending}}'**
  String secretsCount(int shown, int total, int pending);

  /// secretsPending
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get secretsPending;

  /// secretsPendingHint
  ///
  /// In en, this message translates to:
  /// **'No value: not injected until you load it'**
  String get secretsPendingHint;

  /// secretsLoaded
  ///
  /// In en, this message translates to:
  /// **'loaded'**
  String get secretsLoaded;

  /// secretsLoadValue
  ///
  /// In en, this message translates to:
  /// **'Load value'**
  String get secretsLoadValue;

  /// projectsSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get projectsSearchHint;

  /// projectsFilterRunning
  ///
  /// In en, this message translates to:
  /// **'With a running session'**
  String get projectsFilterRunning;

  /// projectsEmptyBody
  ///
  /// In en, this message translates to:
  /// **'Create the first one with +.'**
  String get projectsEmptyBody;

  /// projectsReadOnly
  ///
  /// In en, this message translates to:
  /// **'read only'**
  String get projectsReadOnly;

  /// projectsAgents
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 agent} other{{count} agents}}'**
  String projectsAgents(int count);

  /// projectsSessions
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String projectsSessions(int count);

  /// projectsRunning
  ///
  /// In en, this message translates to:
  /// **'session running'**
  String get projectsRunning;

  /// projectsPathLabel
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get projectsPathLabel;

  /// projectsRepoLabel
  ///
  /// In en, this message translates to:
  /// **'Repo'**
  String get projectsRepoLabel;

  /// projectsWorkflowsLabel
  ///
  /// In en, this message translates to:
  /// **'Workflows'**
  String get projectsWorkflowsLabel;

  /// projectsHooksLabel
  ///
  /// In en, this message translates to:
  /// **'Hooks'**
  String get projectsHooksLabel;

  /// projectsKnowledgeLabel
  ///
  /// In en, this message translates to:
  /// **'Knowledge bases'**
  String get projectsKnowledgeLabel;

  /// boardsSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search boards'**
  String get boardsSearchHint;

  /// boardsFilterFailing
  ///
  /// In en, this message translates to:
  /// **'Failing'**
  String get boardsFilterFailing;

  /// boardsGroup
  ///
  /// In en, this message translates to:
  /// **'#{project} · {count}'**
  String boardsGroup(String project, int count);

  /// boardsRunsCommands
  ///
  /// In en, this message translates to:
  /// **'Runs commands on your machine, not just HTTP'**
  String get boardsRunsCommands;

  /// boardsFields
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 field} other{{count} fields}}'**
  String boardsFields(int count);

  /// boardsActions
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 action} other{{count} actions}}'**
  String boardsActions(int count);

  /// boardsNoRuns
  ///
  /// In en, this message translates to:
  /// **'no runs'**
  String get boardsNoRuns;

  /// boardsLastRun
  ///
  /// In en, this message translates to:
  /// **'last run'**
  String get boardsLastRun;

  /// boardsRunOk
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get boardsRunOk;

  /// boardsRunFailed
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get boardsRunFailed;

  /// boardsFieldsLabel
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get boardsFieldsLabel;

  /// boardsActionsLabel
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get boardsActionsLabel;

  /// boardsRunsLabel
  ///
  /// In en, this message translates to:
  /// **'Recent runs'**
  String get boardsRunsLabel;

  /// boardsRunsSummary
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =0{no runs} =1{1} other{{total}}}{failed, plural, =0{} =1{ · 1 failed} other{ · {failed} failed}}'**
  String boardsRunsSummary(int total, int failed);

  /// requirementsSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search requirements'**
  String get requirementsSearchHint;

  /// requirementsFilterOpen
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get requirementsFilterOpen;

  /// requirementsFilterAnswered
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get requirementsFilterAnswered;

  /// requirementsFilterClosed
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get requirementsFilterClosed;

  /// requirementsEmptyTitle
  ///
  /// In en, this message translates to:
  /// **'No requirements yet'**
  String get requirementsEmptyTitle;

  /// requirementsRoute
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String requirementsRoute(String from, String to);

  /// requirementsDeletedProject
  ///
  /// In en, this message translates to:
  /// **'(deleted project)'**
  String get requirementsDeletedProject;

  /// requirementsFromLabel
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get requirementsFromLabel;

  /// requirementsToLabel
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get requirementsToLabel;

  /// requirementsContextLabel
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get requirementsContextLabel;

  /// requirementsThreadLabel
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get requirementsThreadLabel;

  /// requirementsTaskLabel
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get requirementsTaskLabel;

  /// requirementsOpenThread
  ///
  /// In en, this message translates to:
  /// **'Open thread'**
  String get requirementsOpenThread;

  /// requirementsNoThread
  ///
  /// In en, this message translates to:
  /// **'no messages yet'**
  String get requirementsNoThread;

  /// requirementsThreadSummary
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}} · last one {ago}'**
  String requirementsThreadSummary(int count, String ago);

  /// requirementsStatusOpen
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get requirementsStatusOpen;

  /// requirementsStatusTaken
  ///
  /// In en, this message translates to:
  /// **'taken'**
  String get requirementsStatusTaken;

  /// requirementsStatusInProgress
  ///
  /// In en, this message translates to:
  /// **'in progress'**
  String get requirementsStatusInProgress;

  /// requirementsStatusAnswered
  ///
  /// In en, this message translates to:
  /// **'answered'**
  String get requirementsStatusAnswered;

  /// requirementsStatusClosed
  ///
  /// In en, this message translates to:
  /// **'closed'**
  String get requirementsStatusClosed;

  /// requirementsStatusCancelled
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get requirementsStatusCancelled;

  /// requirementsStatusExternal
  ///
  /// In en, this message translates to:
  /// **'external'**
  String get requirementsStatusExternal;

  /// locksSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search locked items'**
  String get locksSearchHint;

  /// locksFilterSystem
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get locksFilterSystem;

  /// locksIntro
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing locked yet. A lock does not stop you: it stops the tools — an agent that wants to change or delete a locked item has to ask your permission first, saying what it will change and why.} =1{There is 1 locked item. An agent that wants to change or delete it has to ask your permission first, saying what it will change and why.} other{There are {count} locked items. An agent that wants to change or delete them has to ask your permission first, saying what it will change and why.}}'**
  String locksIntro(int count);

  /// locksGroup
  ///
  /// In en, this message translates to:
  /// **'{kind} · {count}'**
  String locksGroup(String kind, int count);

  /// locksLockedAgo
  ///
  /// In en, this message translates to:
  /// **'locked {ago}'**
  String locksLockedAgo(String ago);

  /// locksSystemMeta
  ///
  /// In en, this message translates to:
  /// **'fixed: it is what makes locking or unlocking through a tool also ask your permission'**
  String get locksSystemMeta;

  /// locksKindSkill
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get locksKindSkill;

  /// locksKindRule
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get locksKindRule;

  /// locksKindTool
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get locksKindTool;

  /// locksKindAgent
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get locksKindAgent;

  /// locksKindWorkflow
  ///
  /// In en, this message translates to:
  /// **'Workflows'**
  String get locksKindWorkflow;

  /// locksKindProject
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get locksKindProject;

  /// locksKindHook
  ///
  /// In en, this message translates to:
  /// **'Hooks'**
  String get locksKindHook;

  /// locksKindMcpServer
  ///
  /// In en, this message translates to:
  /// **'MCP integrations'**
  String get locksKindMcpServer;

  /// locksKindKnowledgeBase
  ///
  /// In en, this message translates to:
  /// **'Knowledge bases'**
  String get locksKindKnowledgeBase;

  /// locksKindBoard
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get locksKindBoard;

  /// locksKindSecret
  ///
  /// In en, this message translates to:
  /// **'Secrets'**
  String get locksKindSecret;

  /// locksKindRegistry
  ///
  /// In en, this message translates to:
  /// **'Lock registry'**
  String get locksKindRegistry;

  /// knowledgeSearchHint
  ///
  /// In en, this message translates to:
  /// **'Search the bases'**
  String get knowledgeSearchHint;

  /// knowledgeSyncAll
  ///
  /// In en, this message translates to:
  /// **'Update all bases'**
  String get knowledgeSyncAll;

  /// knowledgeEditBase
  ///
  /// In en, this message translates to:
  /// **'Edit base'**
  String get knowledgeEditBase;

  /// knowledgeSyncGit
  ///
  /// In en, this message translates to:
  /// **'Update (git pull)'**
  String get knowledgeSyncGit;

  /// knowledgeRescan
  ///
  /// In en, this message translates to:
  /// **'Rescan the folder'**
  String get knowledgeRescan;

  /// knowledgeSourceGit
  ///
  /// In en, this message translates to:
  /// **'Git repo'**
  String get knowledgeSourceGit;

  /// knowledgeSourceLocal
  ///
  /// In en, this message translates to:
  /// **'Local folder'**
  String get knowledgeSourceLocal;

  /// knowledgeDocs
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 doc} other{{count} docs}}'**
  String knowledgeDocs(int count);

  /// knowledgeEmpty
  ///
  /// In en, this message translates to:
  /// **'No knowledge bases yet. Create one with +: a folder you already have on disk, or a git repo.'**
  String get knowledgeEmpty;

  /// knowledgeNoResultsBody
  ///
  /// In en, this message translates to:
  /// **'Searches base names and document paths. Clear the search to see the whole tree.'**
  String get knowledgeNoResultsBody;

  /// knowledgePickDocument
  ///
  /// In en, this message translates to:
  /// **'Pick a document from the tree. These are your bases:'**
  String get knowledgePickDocument;

  /// settingsSectionGeneral
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsSectionGeneral;

  /// settingsSectionJobsApi
  ///
  /// In en, this message translates to:
  /// **'Jobs API'**
  String get settingsSectionJobsApi;

  /// settingsSectionChatGpt
  ///
  /// In en, this message translates to:
  /// **'ChatGPT'**
  String get settingsSectionChatGpt;

  /// settingsSectionLocks
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get settingsSectionLocks;

  /// settingsBadgeNoWorker
  ///
  /// In en, this message translates to:
  /// **'no worker'**
  String get settingsBadgeNoWorker;

  /// settingsChatTextSizeHelp
  ///
  /// In en, this message translates to:
  /// **'Only the conversation threads.'**
  String get settingsChatTextSizeHelp;

  /// settingsStatusLabel
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get settingsStatusLabel;

  /// settingsTokenLabel
  ///
  /// In en, this message translates to:
  /// **'Token'**
  String get settingsTokenLabel;

  /// settingsJobsApiRunning
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get settingsJobsApiRunning;

  /// settingsJobsApiStopped
  ///
  /// In en, this message translates to:
  /// **'stopped'**
  String get settingsJobsApiStopped;

  /// settingsRegenerate
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get settingsRegenerate;

  /// settingsLockedCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {Nothing locked} =1 {1 locked item} other {{count} locked items}}'**
  String settingsLockedCount(int count);

  /// settingsAboutCommunity
  ///
  /// In en, this message translates to:
  /// **'Discord community'**
  String get settingsAboutCommunity;

  /// settingsAboutWebsite
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get settingsAboutWebsite;

  /// settingsChatGptOff
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get settingsChatGptOff;

  /// settingsChatGptReady
  ///
  /// In en, this message translates to:
  /// **'ready'**
  String get settingsChatGptReady;

  /// settingsChatGptReadyHelp
  ///
  /// In en, this message translates to:
  /// **'Copy the block and paste it into ChatGPT desktop\'s MCP settings.'**
  String get settingsChatGptReadyHelp;

  /// settingsGptMcpMachine
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get settingsGptMcpMachine;

  /// settingsGptMcpConnection
  ///
  /// In en, this message translates to:
  /// **'ChatGPT connection'**
  String get settingsGptMcpConnection;

  /// backupAgeNow
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get backupAgeNow;

  /// backupAgeMinutes
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 minute ago} other {{count} minutes ago}}'**
  String backupAgeMinutes(int count);

  /// backupAgeHours
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 hour ago} other {{count} hours ago}}'**
  String backupAgeHours(int count);

  /// backupAgeDays
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 day ago} other {{count} days ago}}'**
  String backupAgeDays(int count);

  /// backupLastAt
  ///
  /// In en, this message translates to:
  /// **'Last backup {age}'**
  String backupLastAt(String age);

  /// backupNoneYet
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get backupNoneYet;

  /// backupRepoSize
  ///
  /// In en, this message translates to:
  /// **'the repo takes {size}'**
  String backupRepoSize(String size);

  /// backupWhereLocal
  ///
  /// In en, this message translates to:
  /// **'only on this machine'**
  String get backupWhereLocal;

  /// backupWhereUnpushed
  ///
  /// In en, this message translates to:
  /// **'not pushed to the remote'**
  String get backupWhereUnpushed;

  /// backupWhereRemote
  ///
  /// In en, this message translates to:
  /// **'pushed to the remote'**
  String get backupWhereRemote;

  /// backupAutoNote
  ///
  /// In en, this message translates to:
  /// **'Catalog changes are pushed on their own a little later; everything else when you press «Back up now». Each backup replaces the previous one.'**
  String get backupAutoNote;

  /// backupNeedsAttention
  ///
  /// In en, this message translates to:
  /// **'check'**
  String get backupNeedsAttention;

  /// backupUpToDate
  ///
  /// In en, this message translates to:
  /// **'up to date'**
  String get backupUpToDate;

  /// backupNow
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// backupFolderLabel
  ///
  /// In en, this message translates to:
  /// **'Vault folder'**
  String get backupFolderLabel;

  /// backupRepoLabel
  ///
  /// In en, this message translates to:
  /// **'Repo'**
  String get backupRepoLabel;

  /// backupRepoHint
  ///
  /// In en, this message translates to:
  /// **'git@github.com:user/keel-vault.git'**
  String get backupRepoHint;

  /// backupChange
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get backupChange;

  /// backupUseThisFolder
  ///
  /// In en, this message translates to:
  /// **'Use this folder'**
  String get backupUseThisFolder;

  /// backupWhatGoesInLabel
  ///
  /// In en, this message translates to:
  /// **'What goes in'**
  String get backupWhatGoesInLabel;

  /// backupWhatGoesIn
  ///
  /// In en, this message translates to:
  /// **'skills, rules, hooks, tools, workflows, MCPs, agents, projects, knowledge bases and settings'**
  String get backupWhatGoesIn;

  /// backupWhatNeverGoesLabel
  ///
  /// In en, this message translates to:
  /// **'What never goes'**
  String get backupWhatNeverGoesLabel;

  /// backupWhatNeverGoes
  ///
  /// In en, this message translates to:
  /// **'chat threads, sessions and secret values (only their names travel)'**
  String get backupWhatNeverGoes;

  /// backupEmptyTitle
  ///
  /// In en, this message translates to:
  /// **'No vault folder yet'**
  String get backupEmptyTitle;

  /// backupEmptyBody
  ///
  /// In en, this message translates to:
  /// **'Choose a folder for the vault —for example ~/keel-knowledge-bases, where your knowledge bases already live— or clone the repo of a vault you already have.'**
  String get backupEmptyBody;

  /// backupNotConfigured
  ///
  /// In en, this message translates to:
  /// **'no vault'**
  String get backupNotConfigured;

  /// backupChooseFolder
  ///
  /// In en, this message translates to:
  /// **'Choose folder…'**
  String get backupChooseFolder;

  /// backupRestoreTitle
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreTitle;

  /// backupRestoreHelp
  ///
  /// In en, this message translates to:
  /// **'From this machine\'s vault, from a cloned repo or from a file. Nothing is applied until you confirm.'**
  String get backupRestoreHelp;

  /// backupRestoreFromVault
  ///
  /// In en, this message translates to:
  /// **'From the vault'**
  String get backupRestoreFromVault;

  /// backupRestoreFromRepo
  ///
  /// In en, this message translates to:
  /// **'Clone a repo…'**
  String get backupRestoreFromRepo;

  /// backupRestoreFromFile
  ///
  /// In en, this message translates to:
  /// **'From a file…'**
  String get backupRestoreFromFile;

  /// backupFileTitle
  ///
  /// In en, this message translates to:
  /// **'Backup to a file'**
  String get backupFileTitle;

  /// backupFileHelp
  ///
  /// In en, this message translates to:
  /// **'One portable file with what you choose, to carry to another machine of yours. It is the only path that carries secret VALUES, and only if you ask for them.'**
  String get backupFileHelp;

  /// backupPreviewTitle
  ///
  /// In en, this message translates to:
  /// **'What it brings and what it overwrites'**
  String get backupPreviewTitle;

  /// backupSectionNothingOverwritten
  ///
  /// In en, this message translates to:
  /// **'{count} · nothing overwritten'**
  String backupSectionNothingOverwritten(int count);

  /// backupSectionOverwrites
  ///
  /// In en, this message translates to:
  /// **'{count} · {overwritten, plural, =1 {1 overwrites yours} other {{overwritten} overwrite yours}}: {names}'**
  String backupSectionOverwrites(int count, int overwritten, String names);

  /// backupOverwriteWarning
  ///
  /// In en, this message translates to:
  /// **'What is marked in red replaces what you have on this machine. A local secret that already has a value is never overwritten.'**
  String get backupOverwriteWarning;

  /// backupRestoreMarked
  ///
  /// In en, this message translates to:
  /// **'Restore what is marked'**
  String get backupRestoreMarked;

  /// backupNotBrought
  ///
  /// In en, this message translates to:
  /// **'not brought'**
  String get backupNotBrought;

  /// backupSectionTools
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get backupSectionTools;

  /// backupSectionRequirements
  ///
  /// In en, this message translates to:
  /// **'Requirements'**
  String get backupSectionRequirements;

  /// backupSectionLayaForms
  ///
  /// In en, this message translates to:
  /// **'Laya forms'**
  String get backupSectionLayaForms;

  /// backupSectionLocks
  ///
  /// In en, this message translates to:
  /// **'Locks'**
  String get backupSectionLocks;

  /// backupExportIntro
  ///
  /// In en, this message translates to:
  /// **'One file with what you choose. References travel by name; working paths and sessions never travel.'**
  String get backupExportIntro;

  /// backupExportWhat
  ///
  /// In en, this message translates to:
  /// **'What travels'**
  String get backupExportWhat;

  /// backupExportSecretsHelp
  ///
  /// In en, this message translates to:
  /// **'The file carries them in plain text. Only to move them to another machine of yours: never share it.'**
  String get backupExportSecretsHelp;

  /// backupImportIntro
  ///
  /// In en, this message translates to:
  /// **'Choose a backup file: before anything is applied you see what it brings and what it would overwrite.'**
  String get backupImportIntro;

  /// backupFileLabel
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get backupFileLabel;

  /// backupNoFileChosen
  ///
  /// In en, this message translates to:
  /// **'None chosen'**
  String get backupNoFileChosen;

  /// backupChooseFile
  ///
  /// In en, this message translates to:
  /// **'Choose file…'**
  String get backupChooseFile;

  /// backupFileKnowledgeDocsNote
  ///
  /// In en, this message translates to:
  /// **'Knowledge documents: {summary}. They go with the Knowledge bases section.'**
  String backupFileKnowledgeDocsNote(String summary);

  /// backupFileSecretsLine
  ///
  /// In en, this message translates to:
  /// **'{count} · {withValue} with a value · creates the missing ones and fills only the pending ones'**
  String backupFileSecretsLine(int count, int withValue);

  /// backupVaultRestoreIntro
  ///
  /// In en, this message translates to:
  /// **'Reads the {fileName} in the vault folder. Nothing is applied until you confirm.'**
  String backupVaultRestoreIntro(String fileName);

  /// backupVaultFileLabel
  ///
  /// In en, this message translates to:
  /// **'Vault backup'**
  String get backupVaultFileLabel;

  /// backupVaultKnowledgeDocsNote
  ///
  /// In en, this message translates to:
  /// **'Knowledge documents in the zip: {summary}. They go with the Knowledge bases section; bases that live inside the vault already came with the repo.'**
  String backupVaultKnowledgeDocsNote(String summary);

  /// backupVaultSecretsNote
  ///
  /// In en, this message translates to:
  /// **'The {count} secrets the backup records are created WITHOUT a value: values never travel in the vault. They stay pending.'**
  String backupVaultSecretsNote(int count);

  /// backupCloneIntro
  ///
  /// In en, this message translates to:
  /// **'Brings the vault repo into an empty folder, adopts it as this machine\'s vault and shows you what the backup brings.'**
  String get backupCloneIntro;

  /// backupDestinationLabel
  ///
  /// In en, this message translates to:
  /// **'Destination folder'**
  String get backupDestinationLabel;

  /// backupNoFolderChosen
  ///
  /// In en, this message translates to:
  /// **'None chosen'**
  String get backupNoFolderChosen;

  /// backupWelcomeTitle
  ///
  /// In en, this message translates to:
  /// **'This system is empty'**
  String get backupWelcomeTitle;

  /// backupWelcomeBody
  ///
  /// In en, this message translates to:
  /// **'If you had Keel on another machine, your vault brings everything back: skills, rules, tools, workflows, MCPs, agents, projects, knowledge bases and settings. Chat threads do not come back, and secrets come back by name, without their values.'**
  String get backupWelcomeBody;

  /// backupWelcomeAdoptNote
  ///
  /// In en, this message translates to:
  /// **'If that folder already has the {fileName} because you cloned the repo by hand, it is adopted as is and nothing is cloned.'**
  String backupWelcomeAdoptNote(String fileName);

  /// backupWelcomeBring
  ///
  /// In en, this message translates to:
  /// **'Bring everything and start'**
  String get backupWelcomeBring;

  /// backupWelcomeSkip
  ///
  /// In en, this message translates to:
  /// **'Start from scratch'**
  String get backupWelcomeSkip;

  /// backupWelcomeEnter
  ///
  /// In en, this message translates to:
  /// **'Done, enter'**
  String get backupWelcomeEnter;

  /// remoteConnected
  ///
  /// In en, this message translates to:
  /// **'connected'**
  String get remoteConnected;

  /// remoteDisconnected
  ///
  /// In en, this message translates to:
  /// **'disconnected'**
  String get remoteDisconnected;

  /// remoteSessionEnded
  ///
  /// In en, this message translates to:
  /// **'session ended'**
  String get remoteSessionEnded;

  /// remoteSignedOutTitle
  ///
  /// In en, this message translates to:
  /// **'Not connected to your Keel API'**
  String get remoteSignedOutTitle;

  /// remoteSessionEndedTitle
  ///
  /// In en, this message translates to:
  /// **'Your session ended'**
  String get remoteSessionEndedTitle;

  /// remoteDeviceLabel
  ///
  /// In en, this message translates to:
  /// **'This machine'**
  String get remoteDeviceLabel;

  /// remoteNodeIdLabel
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get remoteNodeIdLabel;

  /// remoteLastPollLabel
  ///
  /// In en, this message translates to:
  /// **'Last poll'**
  String get remoteLastPollLabel;

  /// remoteLastReportLabel
  ///
  /// In en, this message translates to:
  /// **'Last report'**
  String get remoteLastReportLabel;

  /// remoteTasksTakenLabel
  ///
  /// In en, this message translates to:
  /// **'Tasks taken'**
  String get remoteTasksTakenLabel;

  /// remoteKeelAiLabel
  ///
  /// In en, this message translates to:
  /// **'Keel AI'**
  String get remoteKeelAiLabel;

  /// remoteKeelAiOn
  ///
  /// In en, this message translates to:
  /// **'active: chat with it from the Keel app'**
  String get remoteKeelAiOn;

  /// remoteKeelAiOff
  ///
  /// In en, this message translates to:
  /// **'not running on this PC'**
  String get remoteKeelAiOff;

  /// remoteProjectsLabel
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get remoteProjectsLabel;

  /// pendingRequestWaitingLabel
  ///
  /// In en, this message translates to:
  /// **'WAITING ON YOU'**
  String get pendingRequestWaitingLabel;

  /// pendingRequestSeeFull
  ///
  /// In en, this message translates to:
  /// **'View full'**
  String get pendingRequestSeeFull;

  /// sessionDecisionTitle
  ///
  /// In en, this message translates to:
  /// **'@{handle} · {title}'**
  String sessionDecisionTitle(String handle, String title);

  /// sessionDecisionGrantOnce
  ///
  /// In en, this message translates to:
  /// **'Just this once'**
  String get sessionDecisionGrantOnce;

  /// sessionDecisionGrantSession
  ///
  /// In en, this message translates to:
  /// **'This session'**
  String get sessionDecisionGrantSession;

  /// sessionDecisionGrantProfile
  ///
  /// In en, this message translates to:
  /// **'This agent here'**
  String get sessionDecisionGrantProfile;

  /// sessionDecisionGrantApp
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get sessionDecisionGrantApp;

  /// sessionDecisionAnswerHint
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get sessionDecisionAnswerHint;

  /// sessionDecisionAnswerSubmit
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get sessionDecisionAnswerSubmit;

  /// permissionGrantFullDisk
  ///
  /// In en, this message translates to:
  /// **'Grant full disk access'**
  String get permissionGrantFullDisk;

  /// Grant button of a tool refused because the conversation is in plan mode: granting leaves plan mode.
  ///
  /// In en, this message translates to:
  /// **'Leave plan mode and continue'**
  String get permissionExitPlanMode;

  /// permissionGrantTool
  ///
  /// In en, this message translates to:
  /// **'Allow {tool}'**
  String permissionGrantTool(String tool);

  /// permissionCatalogTitle
  ///
  /// In en, this message translates to:
  /// **'Change to a locked item'**
  String get permissionCatalogTitle;

  /// permissionCatalogItem
  ///
  /// In en, this message translates to:
  /// **'Item: {kind} · {name}'**
  String permissionCatalogItem(String kind, String name);

  /// permissionCatalogIntent
  ///
  /// In en, this message translates to:
  /// **'Intent: {intent}'**
  String permissionCatalogIntent(String intent);

  /// permissionCatalogReason
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String permissionCatalogReason(String reason);

  /// permissionCatalogRequestedBy
  ///
  /// In en, this message translates to:
  /// **'Requested by: {requester}'**
  String permissionCatalogRequestedBy(String requester);

  /// keelSectionTitle
  ///
  /// In en, this message translates to:
  /// **'Keel'**
  String get keelSectionTitle;

  /// keelSectionApprovals
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get keelSectionApprovals;

  /// keelSectionHistory
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get keelSectionHistory;

  /// keelSectionConnection
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get keelSectionConnection;

  /// keelSectionThisMachine
  ///
  /// In en, this message translates to:
  /// **'This machine'**
  String get keelSectionThisMachine;

  /// keelSectionMachines
  ///
  /// In en, this message translates to:
  /// **'Machines'**
  String get keelSectionMachines;

  /// keelSectionRemoteSessions
  ///
  /// In en, this message translates to:
  /// **'Remote sessions'**
  String get keelSectionRemoteSessions;

  /// keelSectionTasks
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get keelSectionTasks;

  /// keelSectionServerChat
  ///
  /// In en, this message translates to:
  /// **'Server chat'**
  String get keelSectionServerChat;

  /// keelSectionApprovalRules
  ///
  /// In en, this message translates to:
  /// **'Approval rules'**
  String get keelSectionApprovalRules;

  /// Keel section menu entry: the keel-api tickets waiting to be worked
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get keelSectionTickets;

  /// To do list with no discovered tickets
  ///
  /// In en, this message translates to:
  /// **'No tickets waiting.'**
  String get keelTicketsEmpty;

  /// Group title of the tickets without a project
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get keelTicketsNoProject;

  /// Opens the choice of the node the ticket runs on, for Keel AI
  ///
  /// In en, this message translates to:
  /// **'Launch'**
  String get keelTicketsLaunch;

  /// Title of the choice of the node, a server or a PC, a ticket launch runs on
  ///
  /// In en, this message translates to:
  /// **'Where should it run?'**
  String get keelTicketsDestinationTitle;

  /// Skips a ticket
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get keelTicketsSkip;

  /// Confirmation title before skipping a ticket
  ///
  /// In en, this message translates to:
  /// **'Skip this ticket?'**
  String get keelTicketsSkipTitle;

  /// Ticket without a description
  ///
  /// In en, this message translates to:
  /// **'No description.'**
  String get keelTicketsNoDescription;

  /// Label of the note sent with a ticket's launch
  ///
  /// In en, this message translates to:
  /// **'Note for Keel AI (optional)'**
  String get keelTicketsNoteLabel;

  /// Hint of the note sent with a ticket's launch
  ///
  /// In en, this message translates to:
  /// **'Where to start, what to watch out for…'**
  String get keelTicketsNoteHint;

  /// Ticket status discovered
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get keelTicketsStatusDiscovered;

  /// Ticket status queued
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get keelTicketsStatusQueued;

  /// Ticket status done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get keelTicketsStatusDone;

  /// Ticket status skipped
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get keelTicketsStatusSkipped;

  /// keelSectionNodeActive
  ///
  /// In en, this message translates to:
  /// **'active node'**
  String get keelSectionNodeActive;

  /// keelSectionPill
  ///
  /// In en, this message translates to:
  /// **'{state} · {host}'**
  String keelSectionPill(String state, String host);

  /// approvalsIntro
  ///
  /// In en, this message translates to:
  /// **'What your machines are waiting for you to decide. A decision here applies as it does from the web or the app, and leaves all three.'**
  String get approvalsIntro;

  /// approvalsSignInForOthers
  ///
  /// In en, this message translates to:
  /// **'Sign in under «Connection» to also see your other machines\' approvals.'**
  String get approvalsSignInForOthers;

  /// approvalsFilterPending
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get approvalsFilterPending;

  /// approvalsFilterPermissions
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get approvalsFilterPermissions;

  /// approvalsFilterSteps
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get approvalsFilterSteps;

  /// approvalsFilterGpt
  ///
  /// In en, this message translates to:
  /// **'GPT'**
  String get approvalsFilterGpt;

  /// approvalsCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{nothing pending} =1{1 pending} other{{count} pending}}'**
  String approvalsCount(int count);

  /// approvalsEmpty
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting for your decision.'**
  String get approvalsEmpty;

  /// approvalsThisMachineGroup
  ///
  /// In en, this message translates to:
  /// **'This machine · {machine}'**
  String approvalsThisMachineGroup(String machine);

  /// approvalsCategoryPermission
  ///
  /// In en, this message translates to:
  /// **'Permission'**
  String get approvalsCategoryPermission;

  /// approvalsCategoryStep
  ///
  /// In en, this message translates to:
  /// **'Step approval'**
  String get approvalsCategoryStep;

  /// approvalsCategoryGpt
  ///
  /// In en, this message translates to:
  /// **'GPT'**
  String get approvalsCategoryGpt;

  /// approvalsCategoryOther
  ///
  /// In en, this message translates to:
  /// **'Approval'**
  String get approvalsCategoryOther;

  /// approvalsLocalHeadline
  ///
  /// In en, this message translates to:
  /// **'{kind} · #{project}: {title}'**
  String approvalsLocalHeadline(String kind, String project, String title);

  /// approvalsGptHeadline
  ///
  /// In en, this message translates to:
  /// **'GPT asks for access to {path}'**
  String approvalsGptHeadline(String path);

  /// approvalsMetaSession
  ///
  /// In en, this message translates to:
  /// **'session «{title}»'**
  String approvalsMetaSession(String title);

  /// approvalsOpenSession
  ///
  /// In en, this message translates to:
  /// **'Open the session'**
  String get approvalsOpenSession;

  /// approvalsOtherMachineHint
  ///
  /// In en, this message translates to:
  /// **'another machine: approve or deny only'**
  String get approvalsOtherMachineHint;

  /// approvalsActionDeny
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get approvalsActionDeny;

  /// approvalsActionApprove
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approvalsActionApprove;

  /// approvalsActionOnce
  ///
  /// In en, this message translates to:
  /// **'Approve once'**
  String get approvalsActionOnce;

  /// approvalsActionSession
  ///
  /// In en, this message translates to:
  /// **'Always in this session'**
  String get approvalsActionSession;

  /// approvalsActionAgent
  ///
  /// In en, this message translates to:
  /// **'This agent here'**
  String get approvalsActionAgent;

  /// approvalsActionAlways
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get approvalsActionAlways;

  /// approvalsActionRead
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get approvalsActionRead;

  /// approvalsActionReadWrite
  ///
  /// In en, this message translates to:
  /// **'Read and write'**
  String get approvalsActionReadWrite;

  /// approvalsHistoryIntro
  ///
  /// In en, this message translates to:
  /// **'What was already decided on your machines: how it ended, who decided and when.'**
  String get approvalsHistoryIntro;

  /// approvalsHistoryEmpty
  ///
  /// In en, this message translates to:
  /// **'Nothing decided yet.'**
  String get approvalsHistoryEmpty;

  /// approvalsHistoryDecidedBy
  ///
  /// In en, this message translates to:
  /// **'decided by {who}'**
  String approvalsHistoryDecidedBy(String who);

  /// approvalsHistoryOnMachine
  ///
  /// In en, this message translates to:
  /// **'answered on the machine'**
  String get approvalsHistoryOnMachine;

  /// approvalStatusPending
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get approvalStatusPending;

  /// approvalStatusDeciding
  ///
  /// In en, this message translates to:
  /// **'applying'**
  String get approvalStatusDeciding;

  /// approvalStatusApproved
  ///
  /// In en, this message translates to:
  /// **'approved'**
  String get approvalStatusApproved;

  /// approvalStatusDenied
  ///
  /// In en, this message translates to:
  /// **'denied'**
  String get approvalStatusDenied;

  /// approvalStatusFailed
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get approvalStatusFailed;

  /// approvalStatusResolvedElsewhere
  ///
  /// In en, this message translates to:
  /// **'resolved on the machine'**
  String get approvalStatusResolvedElsewhere;

  /// approvalsToastView
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get approvalsToastView;

  /// approvalsToastDismiss
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get approvalsToastDismiss;

  /// approvalsNotificationTitle
  ///
  /// In en, this message translates to:
  /// **'Keel · {kind} in #{project}'**
  String approvalsNotificationTitle(String kind, String project);

  /// approvalsNotificationTitleMachine
  ///
  /// In en, this message translates to:
  /// **'Keel · {kind} on {machine}'**
  String approvalsNotificationTitleMachine(String kind, String machine);

  /// dockToolKeel
  ///
  /// In en, this message translates to:
  /// **'Keel approvals'**
  String get dockToolKeel;

  /// approvalRulesIntro
  ///
  /// In en, this message translates to:
  /// **'This machine\'s sessions with «Accept all» turned on from the Keel app: their permissions are approved on their own while they stay open.'**
  String get approvalRulesIntro;

  /// approvalRulesEmpty
  ///
  /// In en, this message translates to:
  /// **'No session on this machine has «Accept all» turned on.'**
  String get approvalRulesEmpty;

  /// approvalRulesNodeOff
  ///
  /// In en, this message translates to:
  /// **'«Accept all» lives on the node, and this machine is not connected as a node. Connect it under «This machine».'**
  String get approvalRulesNodeOff;

  /// threadChangesTitle
  ///
  /// In en, this message translates to:
  /// **'Changes in this step'**
  String get threadChangesTitle;

  /// threadChangesFileCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String threadChangesFileCount(int count);

  /// threadDiffFolded
  ///
  /// In en, this message translates to:
  /// **'… {count, plural, =1{1 unchanged line} other{{count} unchanged lines}} · show'**
  String threadDiffFolded(int count);

  /// threadImpactTitle
  ///
  /// In en, this message translates to:
  /// **'Where it lands'**
  String get threadImpactTitle;

  /// threadImpactSubtitle
  ///
  /// In en, this message translates to:
  /// **'from the changed file to what uses it and to the tests'**
  String get threadImpactSubtitle;

  /// threadImpactSource
  ///
  /// In en, this message translates to:
  /// **'from the step\'s searches and tests'**
  String get threadImpactSource;

  /// threadImpactChanged
  ///
  /// In en, this message translates to:
  /// **'changed · {detail}'**
  String threadImpactChanged(String detail);

  /// threadImpactChangedPlain
  ///
  /// In en, this message translates to:
  /// **'changed'**
  String get threadImpactChangedPlain;

  /// threadImpactTestDetail
  ///
  /// In en, this message translates to:
  /// **'{label} · {detail}'**
  String threadImpactTestDetail(String label, String detail);

  /// threadImpactLegendChanged
  ///
  /// In en, this message translates to:
  /// **'changed / passes'**
  String get threadImpactLegendChanged;

  /// threadImpactLegendFails
  ///
  /// In en, this message translates to:
  /// **'fails'**
  String get threadImpactLegendFails;

  /// threadImpactLegendUses
  ///
  /// In en, this message translates to:
  /// **'uses it, unchanged'**
  String get threadImpactLegendUses;

  /// threadImpactLegendFailPath
  ///
  /// In en, this message translates to:
  /// **'— — the red line is where the failure comes in'**
  String get threadImpactLegendFailPath;

  /// threadCoverageTitle
  ///
  /// In en, this message translates to:
  /// **'Change coverage'**
  String get threadCoverageTitle;

  /// threadCoverageResolved
  ///
  /// In en, this message translates to:
  /// **'{resolved} of {total, plural, =1{1 area resolved} other{{total} areas resolved}}'**
  String threadCoverageResolved(int resolved, int total);

  /// threadCoverageNotApplicable
  ///
  /// In en, this message translates to:
  /// **'{count} not applicable'**
  String threadCoverageNotApplicable(int count);

  /// threadCoverageAreaModel
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get threadCoverageAreaModel;

  /// threadCoverageAreaSerialization
  ///
  /// In en, this message translates to:
  /// **'Serialization'**
  String get threadCoverageAreaSerialization;

  /// threadCoverageAreaPersistence
  ///
  /// In en, this message translates to:
  /// **'Persistence'**
  String get threadCoverageAreaPersistence;

  /// threadCoverageAreaDataMigration
  ///
  /// In en, this message translates to:
  /// **'Data migration'**
  String get threadCoverageAreaDataMigration;

  /// threadCoverageAreaCallers
  ///
  /// In en, this message translates to:
  /// **'Callers'**
  String get threadCoverageAreaCallers;

  /// threadCoverageAreaCompatibility
  ///
  /// In en, this message translates to:
  /// **'Compatibility'**
  String get threadCoverageAreaCompatibility;

  /// threadCoverageAreaTests
  ///
  /// In en, this message translates to:
  /// **'Tests'**
  String get threadCoverageAreaTests;

  /// threadCoverageAreaUi
  ///
  /// In en, this message translates to:
  /// **'UI'**
  String get threadCoverageAreaUi;

  /// threadCoverageStatusSatisfied
  ///
  /// In en, this message translates to:
  /// **'✓ resolved'**
  String get threadCoverageStatusSatisfied;

  /// threadCoverageStatusPending
  ///
  /// In en, this message translates to:
  /// **'○ pending'**
  String get threadCoverageStatusPending;

  /// threadCoverageStatusNotApplicable
  ///
  /// In en, this message translates to:
  /// **'— not applicable'**
  String get threadCoverageStatusNotApplicable;

  /// threadUsageTitle
  ///
  /// In en, this message translates to:
  /// **'Session usage'**
  String get threadUsageTitle;

  /// threadUsageSubtitle
  ///
  /// In en, this message translates to:
  /// **'context and time per agent'**
  String get threadUsageSubtitle;

  /// threadUsageShareTime
  ///
  /// In en, this message translates to:
  /// **'{percent} % · {duration}'**
  String threadUsageShareTime(int percent, String duration);

  /// threadUsageSubagents
  ///
  /// In en, this message translates to:
  /// **'↳ {label}'**
  String threadUsageSubagents(String label);

  /// threadDurationSeconds
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String threadDurationSeconds(int count);

  /// threadDurationHoursMinutes
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String threadDurationHoursMinutes(int hours, int minutes);

  /// threadTokensCount
  ///
  /// In en, this message translates to:
  /// **'{count} tok'**
  String threadTokensCount(int count);

  /// threadTokensThousands
  ///
  /// In en, this message translates to:
  /// **'{count} k tok'**
  String threadTokensThousands(int count);

  /// threadTokensMillions
  ///
  /// In en, this message translates to:
  /// **'{count} M tok'**
  String threadTokensMillions(String count);

  /// threadVerdictByline
  ///
  /// In en, this message translates to:
  /// **' · {author} · {time}'**
  String threadVerdictByline(String author, String time);

  /// threadVerdictCheckOk
  ///
  /// In en, this message translates to:
  /// **'✓ {label}'**
  String threadVerdictCheckOk(String label);

  /// threadVerdictCheckFailed
  ///
  /// In en, this message translates to:
  /// **'✗ {label}'**
  String threadVerdictCheckFailed(String label);

  /// threadVerdictCheckPending
  ///
  /// In en, this message translates to:
  /// **'○ {label}'**
  String threadVerdictCheckPending(String label);

  /// threadVerdictNext
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get threadVerdictNext;

  /// threadVerdictEvidence
  ///
  /// In en, this message translates to:
  /// **'See evidence'**
  String get threadVerdictEvidence;

  /// mermaidRenderFailed
  ///
  /// In en, this message translates to:
  /// **'Could not draw the diagram ({error})'**
  String mermaidRenderFailed(String error);

  /// reportFenceAgent
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get reportFenceAgent;

  /// reportFenceDone
  ///
  /// In en, this message translates to:
  /// **'Work completed'**
  String get reportFenceDone;

  /// reportFenceStation
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get reportFenceStation;

  /// reportFencePlan
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get reportFencePlan;

  /// reportFenceProject
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get reportFenceProject;

  /// reportFenceRule
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get reportFenceRule;

  /// reportFenceSkill
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get reportFenceSkill;

  /// reportFenceWorkflow
  ///
  /// In en, this message translates to:
  /// **'Workflow'**
  String get reportFenceWorkflow;

  /// reportFieldEmpty
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get reportFieldEmpty;

  /// reportFieldAgents
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get reportFieldAgents;

  /// reportFieldCapabilities
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get reportFieldCapabilities;

  /// reportFieldFolder
  ///
  /// In en, this message translates to:
  /// **'Working directory'**
  String get reportFieldFolder;

  /// reportFieldKnowledge
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get reportFieldKnowledge;

  /// reportFieldContent
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get reportFieldContent;

  /// reportFieldWhen
  ///
  /// In en, this message translates to:
  /// **'When it applies'**
  String get reportFieldWhen;

  /// reportFieldGates
  ///
  /// In en, this message translates to:
  /// **'Quality gates'**
  String get reportFieldGates;

  /// reportFieldGlobal
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get reportFieldGlobal;

  /// reportFieldHandle
  ///
  /// In en, this message translates to:
  /// **'Handle'**
  String get reportFieldHandle;

  /// reportFieldInstructions
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get reportFieldInstructions;

  /// reportFieldMcps
  ///
  /// In en, this message translates to:
  /// **'MCPs'**
  String get reportFieldMcps;

  /// reportFieldName
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get reportFieldName;

  /// reportFieldPurpose
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get reportFieldPurpose;

  /// reportFieldPoints
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get reportFieldPoints;

  /// reportFieldRules
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get reportFieldRules;

  /// reportFieldOwner
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get reportFieldOwner;

  /// reportFieldRole
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get reportFieldRole;

  /// reportFieldSkills
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get reportFieldSkills;

  /// reportFieldType
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get reportFieldType;

  /// reportFieldTools
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get reportFieldTools;

  /// reportFieldWorkflows
  ///
  /// In en, this message translates to:
  /// **'Workflows'**
  String get reportFieldWorkflows;

  /// reportFieldHooks
  ///
  /// In en, this message translates to:
  /// **'Hooks'**
  String get reportFieldHooks;

  /// reportFieldMaintained
  ///
  /// In en, this message translates to:
  /// **'Maintained'**
  String get reportFieldMaintained;

  /// reportFieldProvider
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get reportFieldProvider;

  /// reportFieldModel
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get reportFieldModel;

  /// reportFieldEffort
  ///
  /// In en, this message translates to:
  /// **'Effort'**
  String get reportFieldEffort;

  /// reportFieldBuilder
  ///
  /// In en, this message translates to:
  /// **'Builder'**
  String get reportFieldBuilder;

  /// reportFieldBuildsRoadmap
  ///
  /// In en, this message translates to:
  /// **'Builds roadmap'**
  String get reportFieldBuildsRoadmap;

  /// threadTabThread
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get threadTabThread;

  /// threadTabChanges
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get threadTabChanges;

  /// threadTabTools
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get threadTabTools;

  /// threadTabUsage
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get threadTabUsage;

  /// threadTabCount
  ///
  /// In en, this message translates to:
  /// **'{label} · {count}'**
  String threadTabCount(String label, int count);

  /// threadHeaderWorkflow
  ///
  /// In en, this message translates to:
  /// **'workflow {name}'**
  String threadHeaderWorkflow(String name);

  /// threadHeaderStep
  ///
  /// In en, this message translates to:
  /// **'step {current} of {total}'**
  String threadHeaderStep(int current, int total);

  /// threadContextTooltip
  ///
  /// In en, this message translates to:
  /// **'Context: {used} of {total} tokens'**
  String threadContextTooltip(String used, String total);

  /// threadCrewOwner
  ///
  /// In en, this message translates to:
  /// **'owner'**
  String get threadCrewOwner;

  /// threadCrewFilter
  ///
  /// In en, this message translates to:
  /// **'Show only {name}'**
  String threadCrewFilter(String name);

  /// threadStepDone
  ///
  /// In en, this message translates to:
  /// **'✓ {duration}'**
  String threadStepDone(String duration);

  /// threadStepRunning
  ///
  /// In en, this message translates to:
  /// **'● running · {duration}'**
  String threadStepRunning(String duration);

  /// threadStepPending
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get threadStepPending;

  /// threadStepFailed
  ///
  /// In en, this message translates to:
  /// **'✗ failed · {duration}'**
  String threadStepFailed(String duration);

  /// threadToolCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tool} other{{count} tools}}'**
  String threadToolCount(int count);

  /// threadSubagentCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 subagent} other{{count} subagents}}'**
  String threadSubagentCount(int count);

  /// threadToolsMore
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 more tool} other{+{count} more tools}}'**
  String threadToolsMore(int count);

  /// threadToolsShowAll
  ///
  /// In en, this message translates to:
  /// **'show all {count}'**
  String threadToolsShowAll(int count);

  /// threadToolsFold
  ///
  /// In en, this message translates to:
  /// **'collapse'**
  String get threadToolsFold;

  /// threadToolTagMcp
  ///
  /// In en, this message translates to:
  /// **'MCP'**
  String get threadToolTagMcp;

  /// threadToolTagSkill
  ///
  /// In en, this message translates to:
  /// **'skill'**
  String get threadToolTagSkill;

  /// threadToolRunning
  ///
  /// In en, this message translates to:
  /// **'…'**
  String get threadToolRunning;

  /// threadToolOk
  ///
  /// In en, this message translates to:
  /// **'✓ {summary}'**
  String threadToolOk(String summary);

  /// threadToolOkPlain
  ///
  /// In en, this message translates to:
  /// **'✓'**
  String get threadToolOkPlain;

  /// threadToolError
  ///
  /// In en, this message translates to:
  /// **'✗ {summary}'**
  String threadToolError(String summary);

  /// threadToolErrorPlain
  ///
  /// In en, this message translates to:
  /// **'✗'**
  String get threadToolErrorPlain;

  /// threadToolMillis
  ///
  /// In en, this message translates to:
  /// **'{count} ms'**
  String threadToolMillis(int count);

  /// threadToolSeconds
  ///
  /// In en, this message translates to:
  /// **'{value} s'**
  String threadToolSeconds(String value);

  /// threadToolCategoryInternal
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get threadToolCategoryInternal;

  /// threadToolCategorySkill
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get threadToolCategorySkill;

  /// threadToolCategoryMcp
  ///
  /// In en, this message translates to:
  /// **'MCP'**
  String get threadToolCategoryMcp;

  /// threadToolCategoryKeel
  ///
  /// In en, this message translates to:
  /// **'Keel'**
  String get threadToolCategoryKeel;

  /// threadToolPanelName
  ///
  /// In en, this message translates to:
  /// **'Tool'**
  String get threadToolPanelName;

  /// threadToolPanelTarget
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get threadToolPanelTarget;

  /// threadToolPanelResult
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get threadToolPanelResult;

  /// threadToolPanelNoResult
  ///
  /// In en, this message translates to:
  /// **'No result reported.'**
  String get threadToolPanelNoResult;

  /// threadToolPanelStatus
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get threadToolPanelStatus;

  /// threadToolPanelDuration
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get threadToolPanelDuration;

  /// threadToolPanelStarted
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get threadToolPanelStarted;

  /// threadToolStatusRunning
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get threadToolStatusRunning;

  /// threadToolStatusOk
  ///
  /// In en, this message translates to:
  /// **'succeeded'**
  String get threadToolStatusOk;

  /// threadToolStatusError
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get threadToolStatusError;

  /// threadSubagentTitle
  ///
  /// In en, this message translates to:
  /// **'Subagent {type}'**
  String threadSubagentTitle(String type);

  /// threadSubagentParallel
  ///
  /// In en, this message translates to:
  /// **'in parallel'**
  String get threadSubagentParallel;

  /// threadSubagentAsk
  ///
  /// In en, this message translates to:
  /// **'“{ask}”'**
  String threadSubagentAsk(String ask);

  /// threadSubagentShowTools
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{▸ show its tool} other{▸ show its {count} tools}}'**
  String threadSubagentShowTools(int count);

  /// threadSubagentShowAll
  ///
  /// In en, this message translates to:
  /// **'▸ show all'**
  String get threadSubagentShowAll;

  /// threadSubagentFold
  ///
  /// In en, this message translates to:
  /// **'▾ collapse'**
  String get threadSubagentFold;

  /// threadMessageChangesTitle
  ///
  /// In en, this message translates to:
  /// **'Changes in this message'**
  String get threadMessageChangesTitle;

  /// threadSessionChangesTitle
  ///
  /// In en, this message translates to:
  /// **'Session changes'**
  String get threadSessionChangesTitle;

  /// threadChangesEmpty
  ///
  /// In en, this message translates to:
  /// **'This session has not changed any files yet.'**
  String get threadChangesEmpty;

  /// threadToolsEmpty
  ///
  /// In en, this message translates to:
  /// **'No tools used yet.'**
  String get threadToolsEmpty;

  /// threadUsageEmpty
  ///
  /// In en, this message translates to:
  /// **'No usage measured yet.'**
  String get threadUsageEmpty;

  /// threadVerdictNextTo
  ///
  /// In en, this message translates to:
  /// **'Continue: {step}'**
  String threadVerdictNextTo(String step);

  /// automodeNewWatcher
  ///
  /// In en, this message translates to:
  /// **'New watcher'**
  String get automodeNewWatcher;

  /// markdownTableRows
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 row} other {{count} rows}}'**
  String markdownTableRows(int count);

  /// verificationTitle
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get verificationTitle;

  /// verificationSummaryOk
  ///
  /// In en, this message translates to:
  /// **'{count} done'**
  String verificationSummaryOk(int count);

  /// verificationSummaryFailed
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String verificationSummaryFailed(int count);

  /// verificationSummaryPending
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String verificationSummaryPending(int count);

  /// verificationSummaryNotDone
  ///
  /// In en, this message translates to:
  /// **'{count} not done'**
  String verificationSummaryNotDone(int count);

  /// verificationPillOk
  ///
  /// In en, this message translates to:
  /// **'passes'**
  String get verificationPillOk;

  /// verificationPillFailed
  ///
  /// In en, this message translates to:
  /// **'fails'**
  String get verificationPillFailed;

  /// verificationPillPending
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get verificationPillPending;

  /// verificationPillNotDone
  ///
  /// In en, this message translates to:
  /// **'not done'**
  String get verificationPillNotDone;

  /// counterfactualsTitle
  ///
  /// In en, this message translates to:
  /// **'Counterfactuals'**
  String get counterfactualsTitle;

  /// counterfactualsCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 change} other {{count} changes}}'**
  String counterfactualsCount(int count);

  /// counterfactualsAllRestored
  ///
  /// In en, this message translates to:
  /// **'all restored'**
  String get counterfactualsAllRestored;

  /// counterfactualsNotRestored
  ///
  /// In en, this message translates to:
  /// **'{count} not restored'**
  String counterfactualsNotRestored(int count);

  /// counterfactualBreaks
  ///
  /// In en, this message translates to:
  /// **'breaks'**
  String get counterfactualBreaks;

  /// counterfactualWhy
  ///
  /// In en, this message translates to:
  /// **'why'**
  String get counterfactualWhy;

  /// counterfactualUncaught
  ///
  /// In en, this message translates to:
  /// **'no test catches it'**
  String get counterfactualUncaught;

  /// testRunRunningTitle
  ///
  /// In en, this message translates to:
  /// **'Running tests'**
  String get testRunRunningTitle;

  /// testRunPassedCount
  ///
  /// In en, this message translates to:
  /// **'{count} passing'**
  String testRunPassedCount(int count);

  /// testRunFailedCount
  ///
  /// In en, this message translates to:
  /// **'{count} failing'**
  String testRunFailedCount(int count);

  /// testRunRunningCount
  ///
  /// In en, this message translates to:
  /// **'{count} running'**
  String testRunRunningCount(int count);

  /// testRunQueuedCount
  ///
  /// In en, this message translates to:
  /// **'{count} queued'**
  String testRunQueuedCount(int count);

  /// testRunSkippedCount
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String testRunSkippedCount(int count);

  /// testRunFailedOfTotal
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {failing} other {failing}} of {total}'**
  String testRunFailedOfTotal(int count, int total);

  /// testRunPassedWord
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {passing} other {passing}}'**
  String testRunPassedWord(int count);

  /// testRunFilterAll
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get testRunFilterAll;

  /// testRunFilterFailed
  ///
  /// In en, this message translates to:
  /// **'Failing {count}'**
  String testRunFilterFailed(int count);

  /// testRunFilterPassed
  ///
  /// In en, this message translates to:
  /// **'Passing {count}'**
  String testRunFilterPassed(int count);

  /// testRunMoreFiles
  ///
  /// In en, this message translates to:
  /// **'+ {count} more files · failing ones open on their own'**
  String testRunMoreFiles(int count);

  /// testRunMoreTests
  ///
  /// In en, this message translates to:
  /// **'+ {count} more tests'**
  String testRunMoreTests(int count);

  /// testRunTestRunning
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get testRunTestRunning;

  /// testRunCopyFailure
  ///
  /// In en, this message translates to:
  /// **'Copy the failure'**
  String get testRunCopyFailure;

  /// testRunCopied
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get testRunCopied;

  /// testRunEmpty
  ///
  /// In en, this message translates to:
  /// **'Waiting for the first tests…'**
  String get testRunEmpty;

  /// testRunFilterEmpty
  ///
  /// In en, this message translates to:
  /// **'No tests match this filter'**
  String get testRunFilterEmpty;

  /// testRunDurationMs
  ///
  /// In en, this message translates to:
  /// **'{count} ms'**
  String testRunDurationMs(int count);

  /// testRunDurationSeconds
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String testRunDurationSeconds(String seconds);

  /// testRunFileProgress
  ///
  /// In en, this message translates to:
  /// **'{done} / {total}'**
  String testRunFileProgress(int done, int total);

  /// threadImpactMoreFiles
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 more file} other{+{count} more files}}'**
  String threadImpactMoreFiles(int count);

  /// threadImpactUsesReads
  ///
  /// In en, this message translates to:
  /// **'reads it · unchanged'**
  String get threadImpactUsesReads;

  /// threadAskLine
  ///
  /// In en, this message translates to:
  /// **'ask'**
  String get threadAskLine;

  /// threadAskLineNumber
  ///
  /// In en, this message translates to:
  /// **'line {number}'**
  String threadAskLineNumber(int number);

  /// threadAskLineSend
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get threadAskLineSend;

  /// planTaskVersion
  ///
  /// In en, this message translates to:
  /// **' · v{version}'**
  String planTaskVersion(int version);

  /// planStatusDone
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get planStatusDone;

  /// planStatusRunning
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get planStatusRunning;

  /// planStatusPending
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get planStatusPending;

  /// planStatusFailed
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get planStatusFailed;

  /// planStatusDiscarded
  ///
  /// In en, this message translates to:
  /// **'discarded'**
  String get planStatusDiscarded;

  /// planDetailTicket
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get planDetailTicket;

  /// planDetailOwner
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get planDetailOwner;

  /// planDetailStep
  ///
  /// In en, this message translates to:
  /// **'Flow step'**
  String get planDetailStep;

  /// planDetailStarted
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get planDetailStarted;

  /// planDetailUses
  ///
  /// In en, this message translates to:
  /// **'Uses'**
  String get planDetailUses;

  /// planDetailLastSaid
  ///
  /// In en, this message translates to:
  /// **'Last thing it said'**
  String get planDetailLastSaid;

  /// planDetailStepOf
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String planDetailStepOf(int current, int total);

  /// planTicketOpenLinear
  ///
  /// In en, this message translates to:
  /// **'open in Linear ↗'**
  String get planTicketOpenLinear;

  /// planTicketOpenGithub
  ///
  /// In en, this message translates to:
  /// **'open in GitHub ↗'**
  String get planTicketOpenGithub;

  /// planClosedComplete
  ///
  /// In en, this message translates to:
  /// **'plan complete'**
  String get planClosedComplete;

  /// planClosedDiscarded
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{plan closed · 1 discarded} other{plan closed · {count} discarded}}'**
  String planClosedDiscarded(int count);

  /// planActionMenu
  ///
  /// In en, this message translates to:
  /// **'⋯ discard'**
  String get planActionMenu;

  /// planActionDiscard
  ///
  /// In en, this message translates to:
  /// **'Discard this task'**
  String get planActionDiscard;

  /// planActionComplete
  ///
  /// In en, this message translates to:
  /// **'✓ Mark as complete'**
  String get planActionComplete;

  /// planActionGoToStep
  ///
  /// In en, this message translates to:
  /// **'Go to the step in the thread'**
  String get planActionGoToStep;

  /// testRunRowRunning
  ///
  /// In en, this message translates to:
  /// **'● running · {clock}'**
  String testRunRowRunning(String clock);

  /// testRunRowFailed
  ///
  /// In en, this message translates to:
  /// **'✗ {count, plural, =1 {1 failing} other {{count} failing}} · {clock}'**
  String testRunRowFailed(int count, String clock);

  /// testRunRowPassed
  ///
  /// In en, this message translates to:
  /// **'✓ {count, plural, =1 {1 passes} other {{count} pass}} · {clock}'**
  String testRunRowPassed(int count, String clock);

  /// referencePeekLine
  ///
  /// In en, this message translates to:
  /// **'line {line}'**
  String referencePeekLine(int line);

  /// referencePeekLines
  ///
  /// In en, this message translates to:
  /// **'lines {from}–{to}'**
  String referencePeekLines(int from, int to);

  /// referencePeekRepo
  ///
  /// In en, this message translates to:
  /// **'in the #{name} repo'**
  String referencePeekRepo(String name);

  /// referencePeekAsItIsNow
  ///
  /// In en, this message translates to:
  /// **'as it is now'**
  String get referencePeekAsItIsNow;

  /// referencePeekSessionChange
  ///
  /// In en, this message translates to:
  /// **'this session\'s change on this line: {change}'**
  String referencePeekSessionChange(String change);

  /// referencePeekMessageChange
  ///
  /// In en, this message translates to:
  /// **'this message\'s change on this line: {change}'**
  String referencePeekMessageChange(String change);

  /// referencePeekChangeNone
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get referencePeekChangeNone;

  /// referencePeekChangeAdded
  ///
  /// In en, this message translates to:
  /// **'added it'**
  String get referencePeekChangeAdded;

  /// referencePeekChangeChanged
  ///
  /// In en, this message translates to:
  /// **'changed it'**
  String get referencePeekChangeChanged;

  /// referencePeekCopy
  ///
  /// In en, this message translates to:
  /// **'⧉ copy'**
  String get referencePeekCopy;

  /// referencePeekCopied
  ///
  /// In en, this message translates to:
  /// **'✓ copied'**
  String get referencePeekCopied;

  /// referencePeekWholeFile
  ///
  /// In en, this message translates to:
  /// **'whole file'**
  String get referencePeekWholeFile;

  /// referencePeekClose
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get referencePeekClose;

  /// referencePeekLinesBefore
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 line before} other {{count} lines before}} · show'**
  String referencePeekLinesBefore(int count);

  /// referencePeekLinesAfter
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 line after} other {{count} lines after}} · show'**
  String referencePeekLinesAfter(int count);

  /// referencePeekMatches
  ///
  /// In en, this message translates to:
  /// **'{count} matches · pick one'**
  String referencePeekMatches(int count);

  /// referencePeekEntries
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 item} other {{count} items}}'**
  String referencePeekEntries(int count);

  /// closingReadyTitle
  ///
  /// In en, this message translates to:
  /// **'{title} · ready for review'**
  String closingReadyTitle(String title);

  /// closingNoGoTitle
  ///
  /// In en, this message translates to:
  /// **'{title} · NO-GO · not delivered'**
  String closingNoGoTitle(String title);

  /// closingBlockedTitle
  ///
  /// In en, this message translates to:
  /// **'{title} · blocked · not delivered'**
  String closingBlockedTitle(String title);

  /// closingAgents
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 agent} other {{count} agents}}'**
  String closingAgents(int count);

  /// closingPullRequest
  ///
  /// In en, this message translates to:
  /// **'PR #{number}'**
  String closingPullRequest(int number);

  /// closingNoPullRequest
  ///
  /// In en, this message translates to:
  /// **'no PR'**
  String get closingNoPullRequest;

  /// closingStoppedAt
  ///
  /// In en, this message translates to:
  /// **'stopped at «{step}»'**
  String closingStoppedAt(String step);

  /// closingConfidence
  ///
  /// In en, this message translates to:
  /// **'confidence'**
  String get closingConfidence;

  /// closingOpenPr
  ///
  /// In en, this message translates to:
  /// **'Open PR'**
  String get closingOpenPr;

  /// Badge of the closing card once the session's pull request was merged
  ///
  /// In en, this message translates to:
  /// **'Merged'**
  String get closingMerged;

  /// Section of the closing card listing what Keel did after the pull request was merged
  ///
  /// In en, this message translates to:
  /// **'WORKTREE CLEANUP'**
  String get closingCleanupTitle;

  /// Cleanup step: remove the worktree of the merged branch
  ///
  /// In en, this message translates to:
  /// **'Remove the session\'s worktree'**
  String get closingCleanupRemoveWorktree;

  /// Cleanup step: git pull --ff-only of main in the main worktree
  ///
  /// In en, this message translates to:
  /// **'Pull main in the main tree'**
  String get closingCleanupPullMain;

  /// Cleanup step: git branch -d of the merged branch
  ///
  /// In en, this message translates to:
  /// **'Delete the merged local branch'**
  String get closingCleanupDeleteBranch;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'no worktree has this branch'**
  String get closingCleanupNoWorktree;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'it is the folder the project works in'**
  String get closingCleanupActiveWorktree;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'skipped: it has uncommitted changes'**
  String get closingCleanupUncommitted;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'skipped: it has commits that are not on the remote'**
  String get closingCleanupUnpushed;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'skipped: a worktree still has it checked out'**
  String get closingCleanupBranchInUse;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'the branch no longer exists locally'**
  String get closingCleanupNoBranch;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'skipped: git does not see it merged'**
  String get closingCleanupNotMerged;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'skipped: the main tree is not on main'**
  String get closingCleanupNotOnBase;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'skipped: the main tree has uncommitted changes'**
  String get closingCleanupMainDirty;

  /// Why a cleanup step was skipped
  ///
  /// In en, this message translates to:
  /// **'skipped: the repo has no origin'**
  String get closingCleanupNoRemote;

  /// Why a cleanup step failed; git's own output follows
  ///
  /// In en, this message translates to:
  /// **'git failed'**
  String get closingCleanupGitError;

  /// closingRetry
  ///
  /// In en, this message translates to:
  /// **'Implement again'**
  String get closingRetry;

  /// closingCopySummary
  ///
  /// In en, this message translates to:
  /// **'⧉ copy summary'**
  String get closingCopySummary;

  /// closingCopied
  ///
  /// In en, this message translates to:
  /// **'✓ copied'**
  String get closingCopied;

  /// closingDoneTitle
  ///
  /// In en, this message translates to:
  /// **'WHAT WAS DONE AND WHY'**
  String get closingDoneTitle;

  /// closingKeptTitle
  ///
  /// In en, this message translates to:
  /// **'WHAT DID LAND'**
  String get closingKeptTitle;

  /// closingNotDoneTitle
  ///
  /// In en, this message translates to:
  /// **'WHAT WASN\'T AND WHY'**
  String get closingNotDoneTitle;

  /// closingNotDoneBlockedTitle
  ///
  /// In en, this message translates to:
  /// **'WHAT WASN\'T DONE AND WHY'**
  String get closingNotDoneBlockedTitle;

  /// closingBlockersTitle
  ///
  /// In en, this message translates to:
  /// **'WHAT STOPPED IT'**
  String get closingBlockersTitle;

  /// closingTestsTitle
  ///
  /// In en, this message translates to:
  /// **'TESTS'**
  String get closingTestsTitle;

  /// closingConfidenceTitle
  ///
  /// In en, this message translates to:
  /// **'CONFIDENCE · HOW IT\'S COMPUTED'**
  String get closingConfidenceTitle;

  /// closingConfidenceNote
  ///
  /// In en, this message translates to:
  /// **'Every factor that applies weighs the same; what wasn\'t tested lowers the confidence instead of being ignored.'**
  String get closingConfidenceNote;

  /// closingTouchedTitle
  ///
  /// In en, this message translates to:
  /// **'WHERE IT TOUCHED'**
  String get closingTouchedTitle;

  /// closingTouchedBrokeTitle
  ///
  /// In en, this message translates to:
  /// **'WHERE IT TOUCHED · AND WHERE IT BROKE'**
  String get closingTouchedBrokeTitle;

  /// closingContextTitle
  ///
  /// In en, this message translates to:
  /// **'WHAT WAS TAKEN INTO ACCOUNT'**
  String get closingContextTitle;

  /// closingFactorTests
  ///
  /// In en, this message translates to:
  /// **'Tests of the change'**
  String get closingFactorTests;

  /// closingFactorCoverage
  ///
  /// In en, this message translates to:
  /// **'Area coverage'**
  String get closingFactorCoverage;

  /// closingFactorAudit
  ///
  /// In en, this message translates to:
  /// **'Audit'**
  String get closingFactorAudit;

  /// closingFactorMutations
  ///
  /// In en, this message translates to:
  /// **'Mutations'**
  String get closingFactorMutations;

  /// closingFactorDevice
  ///
  /// In en, this message translates to:
  /// **'On device'**
  String get closingFactorDevice;

  /// closingDelivery
  ///
  /// In en, this message translates to:
  /// **'Delivery (PR)'**
  String get closingDelivery;

  /// closingDeliveryNoGo
  ///
  /// In en, this message translates to:
  /// **'the audit said NO-GO; no PR is opened'**
  String get closingDeliveryNoGo;

  /// closingDeliveryBlocked
  ///
  /// In en, this message translates to:
  /// **'the case got blocked; no PR is opened'**
  String get closingDeliveryBlocked;

  /// closingFailedTests
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 test fails} other {{count} tests fail}}'**
  String closingFailedTests(int count);

  /// closingTodo
  ///
  /// In en, this message translates to:
  /// **'→ what to do: {todo}'**
  String closingTodo(String todo);

  /// closingKpiFailing
  ///
  /// In en, this message translates to:
  /// **'failing of {total}'**
  String closingKpiFailing(int total);

  /// closingKpiPassing
  ///
  /// In en, this message translates to:
  /// **'all pass'**
  String get closingKpiPassing;

  /// closingKpiMutations
  ///
  /// In en, this message translates to:
  /// **'mutations caught'**
  String get closingKpiMutations;

  /// closingTestedBehaviours
  ///
  /// In en, this message translates to:
  /// **'What they test: {list}.'**
  String closingTestedBehaviours(String list);

  /// closingTouchProduction
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 production file} other {{count} production files}}'**
  String closingTouchProduction(int count);

  /// closingTouchTests
  ///
  /// In en, this message translates to:
  /// **'{count} test'**
  String closingTouchTests(int count);

  /// closingTouchOutOfScope
  ///
  /// In en, this message translates to:
  /// **'outside the ticket: {files}'**
  String closingTouchOutOfScope(String files);

  /// closingFailPathLegend
  ///
  /// In en, this message translates to:
  /// **'the red line is where the failure comes in'**
  String get closingFailPathLegend;

  /// closingContextAgents
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get closingContextAgents;

  /// closingContextSkills
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get closingContextSkills;

  /// closingContextRules
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get closingContextRules;

  /// closingContextDocuments
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get closingContextDocuments;

  /// closingContextTools
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get closingContextTools;

  /// closingSubagents
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 subagent} other {{count} subagents}}'**
  String closingSubagents(int count);

  /// closingKnowledgeBase
  ///
  /// In en, this message translates to:
  /// **'knowledge base: {name}'**
  String closingKnowledgeBase(String name);

  /// closingToolMcp
  ///
  /// In en, this message translates to:
  /// **'MCP'**
  String get closingToolMcp;

  /// closingToolKeel
  ///
  /// In en, this message translates to:
  /// **'Keel'**
  String get closingToolKeel;

  /// threadCrewAll
  ///
  /// In en, this message translates to:
  /// **'Team · {count}'**
  String threadCrewAll(int count);

  /// threadCrewPanelHint
  ///
  /// In en, this message translates to:
  /// **'Pick an agent to see only their part of the thread.'**
  String get threadCrewPanelHint;

  /// diagramDefaultTitle
  ///
  /// In en, this message translates to:
  /// **'Diagram'**
  String get diagramDefaultTitle;

  /// diagramExpand
  ///
  /// In en, this message translates to:
  /// **'⤢ expand'**
  String get diagramExpand;

  /// diagramExpandTooltip
  ///
  /// In en, this message translates to:
  /// **'Open the full diagram, with zoom'**
  String get diagramExpandTooltip;

  /// diagramShowAll
  ///
  /// In en, this message translates to:
  /// **'⤢ see all'**
  String get diagramShowAll;

  /// diagramSavePng
  ///
  /// In en, this message translates to:
  /// **'↓ PNG'**
  String get diagramSavePng;

  /// diagramCopy
  ///
  /// In en, this message translates to:
  /// **'⧉ copy'**
  String get diagramCopy;

  /// diagramCopied
  ///
  /// In en, this message translates to:
  /// **'✓ copied'**
  String get diagramCopied;

  /// diagramCopyTooltip
  ///
  /// In en, this message translates to:
  /// **'Copy the mermaid source'**
  String get diagramCopyTooltip;

  /// diagramFileName
  ///
  /// In en, this message translates to:
  /// **'diagram.png'**
  String get diagramFileName;

  /// diagramPanelHint
  ///
  /// In en, this message translates to:
  /// **'drag or scroll to move · pinch or use the wheel to zoom'**
  String get diagramPanelHint;

  /// githubRefPull
  ///
  /// In en, this message translates to:
  /// **'PR #{number}'**
  String githubRefPull(int number);

  /// githubRefIssue
  ///
  /// In en, this message translates to:
  /// **'Issue #{number}'**
  String githubRefIssue(int number);

  /// planNoticeTitle
  ///
  /// In en, this message translates to:
  /// **'Work plan'**
  String get planNoticeTitle;

  /// planNoticeProgress
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String planNoticeProgress(int done, int total);

  /// agentQuestionAsks
  ///
  /// In en, this message translates to:
  /// **'asks you'**
  String get agentQuestionAsks;

  /// agentQuestionWaiting
  ///
  /// In en, this message translates to:
  /// **'the step is waiting for your answer'**
  String get agentQuestionWaiting;

  /// agentQuestionAnswerHint
  ///
  /// In en, this message translates to:
  /// **'or type your answer…'**
  String get agentQuestionAnswerHint;

  /// prLivePhaseDraft
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get prLivePhaseDraft;

  /// prLivePhaseOpen
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get prLivePhaseOpen;

  /// prLivePhaseMerged
  ///
  /// In en, this message translates to:
  /// **'Merged'**
  String get prLivePhaseMerged;

  /// prLivePhaseClosed
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get prLivePhaseClosed;

  /// prLiveReviewApproved
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get prLiveReviewApproved;

  /// prLiveReviewChangesRequested
  ///
  /// In en, this message translates to:
  /// **'Changes requested'**
  String get prLiveReviewChangesRequested;

  /// prLiveReviewRequired
  ///
  /// In en, this message translates to:
  /// **'Review required'**
  String get prLiveReviewRequired;

  /// prLiveConflicts
  ///
  /// In en, this message translates to:
  /// **'Conflicts'**
  String get prLiveConflicts;

  /// prLiveChecksPassed
  ///
  /// In en, this message translates to:
  /// **'{count} ✓'**
  String prLiveChecksPassed(int count);

  /// prLiveChecksPending
  ///
  /// In en, this message translates to:
  /// **'{count} in progress'**
  String prLiveChecksPending(int count);

  /// prLiveChecksFailed
  ///
  /// In en, this message translates to:
  /// **'{count} ✗'**
  String prLiveChecksFailed(int count);

  /// prLiveChecksSkipped
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String prLiveChecksSkipped(int count);

  /// prLiveNoChecks
  ///
  /// In en, this message translates to:
  /// **'No checks'**
  String get prLiveNoChecks;

  /// prLiveLoading
  ///
  /// In en, this message translates to:
  /// **'Reading the status…'**
  String get prLiveLoading;

  /// prLiveUnavailable
  ///
  /// In en, this message translates to:
  /// **'Could not read the PR status'**
  String get prLiveUnavailable;

  /// prLiveCheckQueued
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get prLiveCheckQueued;

  /// prLiveCheckRunning
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get prLiveCheckRunning;

  /// prLiveCheckPassed
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get prLiveCheckPassed;

  /// prLiveCheckFailed
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get prLiveCheckFailed;

  /// prLiveCheckSkipped
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get prLiveCheckSkipped;

  /// prReviewNotice
  ///
  /// In en, this message translates to:
  /// **'PR #{number}: {count} new review comments, the session is attending them'**
  String prReviewNotice(int number, int count);

  /// prReviewNoticeDismiss
  ///
  /// In en, this message translates to:
  /// **'Dismiss notice'**
  String get prReviewNoticeDismiss;

  /// prReviewSessionPrompt
  ///
  /// In en, this message translates to:
  /// **'There are {count} new review comments on PR #{number} ({url}). Attend them following the `github-pr-feedback` skill exactly as it says: investigate each comment against the real code, fix what applies, reply in each thread and push, keeping the skill\'s own preview and approval rules.\n\n{comments}'**
  String prReviewSessionPrompt(
    int count,
    int number,
    String url,
    String comments,
  );

  /// No description provided for @labelRea.
  ///
  /// In en, this message translates to:
  /// **'Rea'**
  String get labelRea;

  /// No description provided for @reaTitle.
  ///
  /// In en, this message translates to:
  /// **'Rea · implementation fidelity'**
  String get reaTitle;

  /// No description provided for @reaIntro.
  ///
  /// In en, this message translates to:
  /// **'Keel proves that an implementation is faithful to what was proposed — a mockup, a business rule or, in a migration, the origin app — with evidence, not opinions. The keel-rea tools capture and compare screens, run verifiers and keep the obligation ledger in TASKS/.rea of each project.'**
  String get reaIntro;

  /// No description provided for @reaStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get reaStatusTitle;

  /// No description provided for @reaServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get reaServerLabel;

  /// No description provided for @reaServerRunning.
  ///
  /// In en, this message translates to:
  /// **'keel-rea is running'**
  String get reaServerRunning;

  /// No description provided for @reaServerIdle.
  ///
  /// In en, this message translates to:
  /// **'Starts with the first step that declares keel-rea'**
  String get reaServerIdle;

  /// No description provided for @reaWorkflowLabel.
  ///
  /// In en, this message translates to:
  /// **'Workflow'**
  String get reaWorkflowLabel;

  /// No description provided for @reaWorkflowSeeded.
  ///
  /// In en, this message translates to:
  /// **'rea is registered; edit it in Processes'**
  String get reaWorkflowSeeded;

  /// No description provided for @reaWorkflowMissing.
  ///
  /// In en, this message translates to:
  /// **'The rea workflow is not registered'**
  String get reaWorkflowMissing;

  /// No description provided for @reaToolsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get reaToolsLabel;

  /// reaToolCounts
  ///
  /// In en, this message translates to:
  /// **'{available} compiled, {pending} pending'**
  String reaToolCounts(int available, int pending);

  /// No description provided for @reaUsageLabel.
  ///
  /// In en, this message translates to:
  /// **'How to use'**
  String get reaUsageLabel;

  /// No description provided for @reaUsage.
  ///
  /// In en, this message translates to:
  /// **'Assign the rea workflow to a project and open a session with it. The first step captures or imports the source and writes the obligations; the second derives tasks in TASKS/ with their screenshots; after implementing, the last steps compare and verify. It only closes with coverage ready.'**
  String get reaUsage;

  /// No description provided for @reaFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get reaFlowTitle;

  /// No description provided for @reaFlowNoDependency.
  ///
  /// In en, this message translates to:
  /// **'Starts the case'**
  String get reaFlowNoDependency;

  /// reaFlowDependsOn
  ///
  /// In en, this message translates to:
  /// **'After: {nodes}'**
  String reaFlowDependsOn(String nodes);

  /// reaToolsTitle
  ///
  /// In en, this message translates to:
  /// **'Compiled tools · {count}'**
  String reaToolsTitle(int count);

  /// reaPendingTitle
  ///
  /// In en, this message translates to:
  /// **'Pending · {count}'**
  String reaPendingTitle(int count);

  /// No description provided for @reaToolAvailable.
  ///
  /// In en, this message translates to:
  /// **'available'**
  String get reaToolAvailable;

  /// No description provided for @reaToolPending.
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get reaToolPending;

  /// No description provided for @reaToolUsageLabel.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get reaToolUsageLabel;

  /// No description provided for @reaToolDependencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Depends on'**
  String get reaToolDependencyLabel;

  /// No description provided for @reaToolTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get reaToolTaskLabel;

  /// Engine chain editor: title when every row is a fallback
  ///
  /// In en, this message translates to:
  /// **'Fallback engines'**
  String get engineChainTitle;

  /// Engine chain editor: title when the first row is the primary engine
  ///
  /// In en, this message translates to:
  /// **'Step engines'**
  String get engineChainStepTitle;

  /// Engine chain editor: when the next engine takes over
  ///
  /// In en, this message translates to:
  /// **'If the provider of the engine before fails (credits, limits, authentication, outage or missing CLI), the same turn runs again on the next one, in this order. A work failure never switches engines.'**
  String get engineChainHelp;

  /// Engine chain editor: empty list of fallbacks
  ///
  /// In en, this message translates to:
  /// **'No fallback engines.'**
  String get engineChainEmpty;

  /// Engine chain editor: empty chain of a workflow step
  ///
  /// In en, this message translates to:
  /// **'No engines of its own: the step uses the member\'s.'**
  String get engineChainStepEmpty;

  /// Engine chain editor: append an engine
  ///
  /// In en, this message translates to:
  /// **'Add engine'**
  String get engineChainAdd;

  /// Engine chain editor: label of the engine that runs the turn
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get engineChainPrimary;

  /// Engine chain editor: label of a fallback row
  ///
  /// In en, this message translates to:
  /// **'Fallback {number}'**
  String engineChainFallback(int number);

  /// Engine chain editor: try this engine earlier
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get engineChainMoveUp;

  /// Engine chain editor: try this engine later
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get engineChainMoveDown;

  /// Engine chain editor: remove this engine
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get engineChainRemove;

  /// Engine chain editor: provider field
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get engineChainProviderLabel;

  /// Engine chain editor: effort field
  ///
  /// In en, this message translates to:
  /// **'Effort'**
  String get engineChainEffortLabel;

  /// An engine chain with nothing in it
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get engineChainNone;

  /// Member engine panel: inherit the agent's fallback engines
  ///
  /// In en, this message translates to:
  /// **'Use the agent\'s fallbacks'**
  String get memberEngineInheritFallbacks;

  /// Member engine panel: the fallback engines the agent has
  ///
  /// In en, this message translates to:
  /// **'The agent\'s: {engines}'**
  String memberEngineAgentFallbacks(Object engines);

  /// Workflow step menu: edit the step's own engine chain
  ///
  /// In en, this message translates to:
  /// **'Engines for this step'**
  String get dockFlowStepEngines;

  /// Workflow step: the engines that take the turn over
  ///
  /// In en, this message translates to:
  /// **'fallback: {engines}'**
  String dockFlowFallbacks(Object engines);

  /// Step engines panel: title
  ///
  /// In en, this message translates to:
  /// **'Engines for \"{step}\"'**
  String stepEnginesTitle(Object step);

  /// Step engines panel: where the chain applies
  ///
  /// In en, this message translates to:
  /// **'Only for this step in #{project}: it wins over the member\'s engine and the agent\'s.'**
  String stepEnginesScope(Object project);

  /// Step engines panel: the step keeps no chain of its own
  ///
  /// In en, this message translates to:
  /// **'Use the member\'s engines'**
  String get stepEnginesInherit;

  /// Step engines panel: the member's effective chain
  ///
  /// In en, this message translates to:
  /// **'The member runs on: {engines}'**
  String stepEnginesMemberChain(Object engines);

  /// usageLocalContext
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get usageLocalContext;

  /// usageLocalClear
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get usageLocalClear;

  /// usageLocalClearTooltip
  ///
  /// In en, this message translates to:
  /// **'Unloads the model from Ollama: its context and memory are freed. A chat keeps its own history.'**
  String get usageLocalClearTooltip;

  /// ruleActivationTitle
  ///
  /// In en, this message translates to:
  /// **'When it applies'**
  String get ruleActivationTitle;

  /// ruleActivationAlways
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get ruleActivationAlways;

  /// ruleActivationOnDemand
  ///
  /// In en, this message translates to:
  /// **'On demand'**
  String get ruleActivationOnDemand;

  /// ruleActivationByFiles
  ///
  /// In en, this message translates to:
  /// **'By files'**
  String get ruleActivationByFiles;

  /// ruleActivationAlwaysHelp
  ///
  /// In en, this message translates to:
  /// **'Travels whole on every turn. For prohibitions and whatever must always hold.'**
  String get ruleActivationAlwaysHelp;

  /// ruleActivationOnDemandHelp
  ///
  /// In en, this message translates to:
  /// **'The agent sees one line and reads the rule when its area comes up. For long guides.'**
  String get ruleActivationOnDemandHelp;

  /// ruleActivationByFilesHelp
  ///
  /// In en, this message translates to:
  /// **'Keel does not let the agent change those files with its edit tools until it has read the rule.'**
  String get ruleActivationByFilesHelp;

  /// ruleDescriptionLabel
  ///
  /// In en, this message translates to:
  /// **'What it is for, in one line'**
  String get ruleDescriptionLabel;

  /// ruleFilesLabel
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get ruleFilesLabel;

  /// ruleFilesHelp
  ///
  /// In en, this message translates to:
  /// **'Separated by commas: lib/**.dart, *.sql'**
  String get ruleFilesHelp;

  /// stepContextTitle
  ///
  /// In en, this message translates to:
  /// **'Context of this step'**
  String get stepContextTitle;

  /// stepContextInherited
  ///
  /// In en, this message translates to:
  /// **'Uses the skills and tools of its agent'**
  String get stepContextInherited;

  /// stepContextHelp
  ///
  /// In en, this message translates to:
  /// **'Skills and tools replace the agent\'s in this step. Rules are added to the agent\'s and the project\'s.'**
  String get stepContextHelp;

  /// stepContextSummary
  ///
  /// In en, this message translates to:
  /// **'{skills, plural, =1{1 skill} other{{skills} skills}} · {rules, plural, =1{1 rule} other{{rules} rules}} · {tools, plural, =1{1 tool} other{{tools} tools}}'**
  String stepContextSummary(int skills, int rules, int tools);

  /// sidebarMenuMemory
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get sidebarMenuMemory;

  /// memoryTitle
  ///
  /// In en, this message translates to:
  /// **'Memory of {project}'**
  String memoryTitle(String project);

  /// memorySearchHint
  ///
  /// In en, this message translates to:
  /// **'Search the memory'**
  String get memorySearchHint;

  /// memoryNewTitle
  ///
  /// In en, this message translates to:
  /// **'New memory'**
  String get memoryNewTitle;

  /// memoryEditTitle
  ///
  /// In en, this message translates to:
  /// **'Edit memory'**
  String get memoryEditTitle;

  /// memoryDescriptionLabel
  ///
  /// In en, this message translates to:
  /// **'What it says, in one line'**
  String get memoryDescriptionLabel;

  /// memoryDescriptionHelp
  ///
  /// In en, this message translates to:
  /// **'The only part every conversation sees. The text is read when it is needed.'**
  String get memoryDescriptionHelp;

  /// memoryContentLabel
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get memoryContentLabel;

  /// memoryKindDecision
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get memoryKindDecision;

  /// memoryKindPreference
  ///
  /// In en, this message translates to:
  /// **'Preference'**
  String get memoryKindPreference;

  /// memoryKindReference
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get memoryKindReference;

  /// memoryKindFact
  ///
  /// In en, this message translates to:
  /// **'Fact'**
  String get memoryKindFact;

  /// memoryForgetTitle
  ///
  /// In en, this message translates to:
  /// **'Forget this memory?'**
  String get memoryForgetTitle;

  /// memoryForgetBody
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is deleted and the agents of the project stop seeing it. It cannot be undone.'**
  String memoryForgetBody(String name);

  /// memoryAuthorPerson
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get memoryAuthorPerson;

  /// memoryWrittenBy
  ///
  /// In en, this message translates to:
  /// **'Written by {author} on {date}'**
  String memoryWrittenBy(String author, String date);

  /// memoryEmptyTitle
  ///
  /// In en, this message translates to:
  /// **'Nothing remembered yet'**
  String get memoryEmptyTitle;

  /// memoryEmptyBody
  ///
  /// In en, this message translates to:
  /// **'The agents save here what will matter in another conversation: decisions, how you like the work done, where things are. You can add your own.'**
  String get memoryEmptyBody;

  /// toolSuggestionsTitle
  ///
  /// In en, this message translates to:
  /// **'Repeated work'**
  String get toolSuggestionsTitle;

  /// toolSuggestionsIntro
  ///
  /// In en, this message translates to:
  /// **'Keel looked at the commands your agents ran, on this machine and without a model. Each one below could be a tool. Nothing is created until you register it.'**
  String get toolSuggestionsIntro;

  /// toolSuggestionsEmptyTitle
  ///
  /// In en, this message translates to:
  /// **'Nothing repeats enough yet'**
  String get toolSuggestionsEmptyTitle;

  /// toolSuggestionsEmptyBody
  ///
  /// In en, this message translates to:
  /// **'A suggestion appears when at least 5 sessions did the same work by hand.'**
  String get toolSuggestionsEmptyBody;

  /// toolSuggestionMeta
  ///
  /// In en, this message translates to:
  /// **'{calls} times in {sessions} sessions'**
  String toolSuggestionMeta(int calls, int sessions);

  /// toolSuggestionReads
  ///
  /// In en, this message translates to:
  /// **'only reads'**
  String get toolSuggestionReads;

  /// toolSuggestionWrites
  ///
  /// In en, this message translates to:
  /// **'makes changes'**
  String get toolSuggestionWrites;

  /// toolSuggestionCovered
  ///
  /// In en, this message translates to:
  /// **'{tool} does it'**
  String toolSuggestionCovered(String tool);

  /// toolSuggestionCreate
  ///
  /// In en, this message translates to:
  /// **'Create tool'**
  String get toolSuggestionCreate;

  /// toolSuggestionStepsLabel
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get toolSuggestionStepsLabel;

  /// toolSuggestionCostLabel
  ///
  /// In en, this message translates to:
  /// **'Typed by hand'**
  String get toolSuggestionCostLabel;

  /// toolSuggestionCost
  ///
  /// In en, this message translates to:
  /// **'About {tokens} tokens so far. Projects: {projects}'**
  String toolSuggestionCost(int tokens, int projects);

  /// toolSuggestionResultLabel
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get toolSuggestionResultLabel;

  /// toolSuggestionTry
  ///
  /// In en, this message translates to:
  /// **'Try in {project}'**
  String toolSuggestionTry(String project);

  /// toolSuggestionNoTrial
  ///
  /// In en, this message translates to:
  /// **'It makes changes, so Keel does not try it. Review the script before you register it.'**
  String get toolSuggestionNoTrial;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'es':
      {
        switch (locale.countryCode) {
          case 'CO':
            return AppLocalizationsEsCo();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
