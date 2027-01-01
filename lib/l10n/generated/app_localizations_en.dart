// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get fleetResumeInterrupted => 'Resume interrupted sessions';

  @override
  String get fleetResumeHelp =>
      'Continue in the same worktrees until the original cutoff.';

  @override
  String get fleetResumeError =>
      'Check the workflows, worktrees, deadline and available slots.';

  @override
  String get fleetActive => 'Active';

  @override
  String get fleetHistory => 'History';

  @override
  String get fleetNew => 'New supervisor';

  @override
  String get fleetSearch => 'Find a supervisor, goal or project';

  @override
  String get fleetSlots => 'Session limit on this device';

  @override
  String get fleetSessions => 'Sessions';

  @override
  String get fleetTimeline => 'Activity';

  @override
  String get fleetEmpty => 'No active supervisors';

  @override
  String get fleetEmptyHelp =>
      'Choose a goal, a workflow and a cutoff time to get started.';

  @override
  String get fleetEmptyPast => 'No completed runs yet';

  @override
  String get fleetNothing => 'No matches';

  @override
  String get fleetHistoryHint =>
      'Finished and cancelled runs will appear here.';

  @override
  String get fleetRestore =>
      'Some local records could not be loaded. New starts are paused.';

  @override
  String get fleetName => 'Supervisor name (optional)';

  @override
  String get fleetStop => 'Cancel supervisor';

  @override
  String get fleetStopHelp =>
      'Only this supervisor’s sessions and queue will stop. Your files and history will remain.';

  @override
  String get fleetKeep => 'Keep running';

  @override
  String get fleetCancel => 'Cancel run';

  @override
  String get fleetStopped => 'Cancelled';

  @override
  String get fleetClosed => 'Cutoff reached';

  @override
  String get fleetDone => 'Completed';

  @override
  String get fleetFail => 'Failed';

  @override
  String get fleetClosing => 'Finishing in-flight work';

  @override
  String get fleetOffline => 'Out of sync';

  @override
  String get fleetNeeds => 'Decision pending';

  @override
  String get fleetLimit => 'Budget reached';

  @override
  String get fleetAuto => 'Resolve technical decisions automatically';

  @override
  String get fleetAsk => 'Manual decisions';

  @override
  String get fleetBudget => 'Token threshold';

  @override
  String get fleetBudgetHelp =>
      'Stops new dispatches based on reported usage. In-flight turns can exceed this limit.';

  @override
  String get fleetUnlimited => 'No limit';

  @override
  String get fleetDelivery => 'Delivery';

  @override
  String get fleetLocal => 'Local only';

  @override
  String get fleetDraft => 'Draft PR';

  @override
  String get fleetMerge => 'PR + auto-merge';

  @override
  String get fleetGate => 'Only after checks, audit and required reviews.';

  @override
  String get fleetHelper =>
      'Select a workflow for each project. Every session gets its own worktree.';

  @override
  String get fleetIsolated =>
      'Local changes only. Sessions sharing a checkout wait their turn.';

  @override
  String get fleetNoFlow => 'Assign a workflow and team before creating a PR.';

  @override
  String get queueTasks => 'Tasks';

  @override
  String get queuePartial => 'Ended with pending tasks';

  @override
  String get queueDone => 'Resolved';

  @override
  String get queueDelivered => 'Delivered, still open';

  @override
  String get queueBlocked => 'Blocked';

  @override
  String get queueRetry => 'Still pending';

  @override
  String get queueParked => 'Waiting for your answer';

  @override
  String get queueStuck => 'No progress';

  @override
  String get queueUntilDone => 'Continue until every task is finished';

  @override
  String get queueUntilDoneHelp => 'Ignores the end time. 7 days at most.';

  @override
  String get queueNeedsMerge =>
      'Tasks are closed only with “PR + auto-merge”. In other modes they are delivered and stay open.';

  @override
  String get fleetCreated => 'Supervisor created';

  @override
  String get fleetConfigured => 'Settings changed';

  @override
  String get fleetApproved => 'Approved';

  @override
  String get fleetDenied => 'Denied';

  @override
  String get fleetRepair => 'Repair requested';

  @override
  String get fleetReopened => 'Step reopened';

  @override
  String get fleetAnswered => 'Answered';

  @override
  String get fleetAdvised => 'Technical consultation';

  @override
  String get fleetResumed => 'Resumed';

  @override
  String get fleetNoLog => 'No events recorded yet';

  @override
  String get fleetWaiting => 'Waiting for a slot or a free checkout';

  @override
  String get fleetLocalLabel => 'On this device';

  @override
  String get fleetMore => 'Show more';

  @override
  String get fleetSettings => 'Settings';

  @override
  String get fleetCapacity => 'Slots';

  @override
  String get fleetPending => 'Needs attention';

  @override
  String get supervisorTitle => 'Supervisor';

  @override
  String get supervisorLink => 'Connect this desktop to Keel to start a run.';

  @override
  String get supervisorOffline =>
      'Could not sync with Keel. Check the connection and API version.';

  @override
  String get supervisorAdd => 'Add project';

  @override
  String get supervisorGoal => 'Approved objective for this project';

  @override
  String get supervisorStart => 'Start now';

  @override
  String get supervisorStop => 'Stop run';

  @override
  String get supervisorStopping => 'Stopped locally. Sync pending.';

  @override
  String get supervisorUntil => 'Last dispatch at';

  @override
  String get supervisorHint =>
      'Keep Keel open. Projects run in parallel. Credit limits retry automatically until the cutoff.';

  @override
  String get supervisorQueued => 'Queued';

  @override
  String get supervisorStarting => 'Starting session';

  @override
  String get supervisorRunning => 'Running';

  @override
  String get supervisorWaiting => 'Waiting for input';

  @override
  String get supervisorCredits => 'Waiting for credits';

  @override
  String get supervisorFailed => 'Could not run or session failed';

  @override
  String get supervisorFinished => 'Session finished';

  @override
  String get supervisorStopped => 'Stopped';

  @override
  String get supervisorOpen => 'Open session';

  @override
  String get supervisorRemove => 'Remove project';

  @override
  String get nightRun => 'Night shift';

  @override
  String get nightNow => 'Now';

  @override
  String get nightNew => 'New objective';

  @override
  String get nightCreate => 'New autonomous objective';

  @override
  String get nightActive => 'Active';

  @override
  String get nightReady => 'Ready';

  @override
  String get nightPaused => 'Paused';

  @override
  String get nightPause => 'Pause';

  @override
  String get nightResume => 'Resume';

  @override
  String get nightObjectives => 'Objectives';

  @override
  String get nightMacro => 'Project group';

  @override
  String get nightAll => 'All projects';

  @override
  String get nightAsk => 'What do you want to achieve?';

  @override
  String get nightRepos => 'Repositories';

  @override
  String get nightContext => 'Context';

  @override
  String get nightDecisions => 'Previous decisions';

  @override
  String get nightKnowledge => 'Knowledge bases';

  @override
  String get nightRoadmap => 'Specifications and roadmap';

  @override
  String get nightSessions => 'Previous sessions';

  @override
  String get nightTasks => 'Pending tasks';

  @override
  String get nightMode => 'Autonomy';

  @override
  String get nightFull => 'Work until the objective is complete';

  @override
  String get nightExisting => 'Only work on existing tasks';

  @override
  String get nightAnalyze => 'Analyze and generate plan';

  @override
  String get nightPlan => 'Work plan';

  @override
  String get nightSave => 'Save objective';

  @override
  String get nightPending => 'No objective yet';

  @override
  String get nightStart => 'Start run';

  @override
  String get nightFrom => 'Start';

  @override
  String get nightEnd => 'End';

  @override
  String get nightOnce => 'Once';

  @override
  String get nightFrequency => 'Repeat';

  @override
  String get nightLimit => 'Parallel sessions';

  @override
  String get nightCredits => 'Credit management';

  @override
  String get nightAuto => 'Resume automatically';

  @override
  String get nightKeep => 'Keep context and progress';

  @override
  String get nightRecovery => 'Recover interrupted sessions on restart';

  @override
  String get nightProvider =>
      'Provider switching follows each agent’s configured chain';

  @override
  String get nightRetry => 'Next retry in';

  @override
  String get nightReset => 'Renewal time unavailable';

  @override
  String get nightIdle => 'No sessions waiting for credits';

  @override
  String get nightDetails => 'View details';

  @override
  String get nightReport => 'Final report';

  @override
  String get nightAudit => 'Verification and audit';

  @override
  String get nightDone => 'Run ended';

  @override
  String get nightSources => 'Local references';

  @override
  String get nightReview =>
      'Review decisions and dependencies, implement the approved scope, test and audit.';

  @override
  String get nightError =>
      'Unable to read a selected repository. Check its folder and permissions.';

  @override
  String get nightBack => 'Back';

  @override
  String get nightSettings => 'Run settings';

  @override
  String get nightSaved => 'Progress saved';

  @override
  String get nightLocal =>
      'Leave Keel open on this computer. The deadline also applies offline.';

  @override
  String get nightCut => 'At cutoff, let running sessions finish';

  @override
  String get nightSummary => 'Generate final report';

  @override
  String get nightMax => 'Select up to 8 repositories per run.';

  @override
  String get nightNoInputs => 'No additional references found';

  @override
  String get nightEdit => 'Edit objective';

  @override
  String get nightAuditWait => 'Pending verification';

  @override
  String get buttonApply => 'Apply';

  @override
  String get buttonApplySelection => 'Apply selection';

  @override
  String get buttonCancel => 'Cancel';

  @override
  String get buttonCreate => 'Create';

  @override
  String buttonCreateEntity(String entity) {
    return 'Create $entity';
  }

  @override
  String get buttonDelete => 'Delete';

  @override
  String get buttonEdit => 'Edit';

  @override
  String get buttonSave => 'Save';

  @override
  String get buttonSearch => 'Search';

  @override
  String get actionCloneVault => 'Clone vault';

  @override
  String get actionCloneAndRead => 'Clone and read';

  @override
  String get actionChooseDestinationAndExport =>
      'Choose destination and export';

  @override
  String get actionExportBackup => 'Export backup';

  @override
  String get actionExportPackage => 'Export a package';

  @override
  String get actionSaveZip => 'Save the zip…';

  @override
  String get actionImportBackup => 'Import backup';

  @override
  String get actionIncludeSecrets => 'Include secrets (with their VALUES)';

  @override
  String get actionReadBackup => 'Read the backup';

  @override
  String get actionRestoreFromVault => 'Restore from the vault';

  @override
  String get actionRestoreSelection => 'Restore selection';

  @override
  String get actionBringEverythingAndStart => 'Bring everything and start';

  @override
  String get actionUnifyInMain => 'Unify in main';

  @override
  String get actionReviewAgain => 'Review again';

  @override
  String get actionStartFromScratch => 'Start from scratch';

  @override
  String get actionReadyEnter => 'All set — continue';

  @override
  String get labelAgents => 'Agents';

  @override
  String get labelWorkflows => 'Workflows';

  @override
  String get labelSkills => 'Skills';

  @override
  String get labelProject => 'Project';

  @override
  String get labelSession => 'Session';

  @override
  String get labelRules => 'Rules';

  @override
  String get labelHooks => 'Hooks';

  @override
  String get labelTools => 'Tools';

  @override
  String get labelIntegrations => 'Integrations';

  @override
  String get labelKnowledgeBases => 'Knowledge Bases';

  @override
  String get labelSecrets => 'Secrets';

  @override
  String get labelSettings => 'Settings';

  @override
  String get messageErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get messageErrorNetwork => 'Could not connect. Check your network.';

  @override
  String get messageErrorFileContainsNothing =>
      'The file contains nothing applicable.';

  @override
  String get messageErrorBackupContainsNothing =>
      'The backup contains nothing applicable.';

  @override
  String messageSuccessCreated(String entity) {
    return '$entity created successfully.';
  }

  @override
  String get messageSuccessSaved => 'Saved.';

  @override
  String messageSuccessDeleted(String entity) {
    return '$entity deleted.';
  }

  @override
  String confirmationDeleteTitle(String entity) {
    return 'Delete $entity?';
  }

  @override
  String get confirmationDeleteMessage =>
      'Are you sure? This cannot be undone.';

  @override
  String get confirmationProceed => 'Proceed';

  @override
  String get placeholderSearchByName => 'Search by name…';

  @override
  String get placeholderFilterResults => 'Filter results…';

  @override
  String get placeholderAskAboutLine => 'Ask about this line…';

  @override
  String get hintFieldRequired => 'Field required.';

  @override
  String get hintEmailInvalid => 'Invalid email.';

  @override
  String get hintPasswordTooShort => 'Password must be at least 8 characters.';

  @override
  String get tooltipWorktreeSeparate => 'Separate worktree';

  @override
  String get tooltipOpenInFinder => 'Open in Finder';

  @override
  String get tooltipCopyToClipboard => 'Copy to clipboard';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español (Colombia)';

  @override
  String get settingLanguage => 'Language';

  @override
  String get settingTheme => 'Theme';

  @override
  String get settingThemeDark => 'Dark';

  @override
  String get settingThemeLight => 'Light';

  @override
  String countAgent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
    );
    return '$_temp0';
  }

  @override
  String countSession(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String countWorkflow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workflows',
      one: '1 workflow',
    );
    return '$_temp0';
  }

  @override
  String countFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results found',
      one: '1 result found',
      zero: 'No results found',
    );
    return '$_temp0';
  }

  @override
  String get pageTitleSettings => 'Settings';

  @override
  String get pageTitleSkillsRegistered => 'Registered Skills';

  @override
  String get pageTitleSecrets => 'Secrets';

  @override
  String get pageTitleHooksRegistered => 'Registered Hooks';

  @override
  String get pageTitleRulesRegistered => 'Registered Rules';

  @override
  String get pageTitleTestBoard => 'Test Board';

  @override
  String get pageTitleTools => 'Tools';

  @override
  String get pageTitleIntegrations => 'Integrations';

  @override
  String get pageTitleMachine => 'Machine';

  @override
  String get pageTitleAgentsRegistered => 'Registered Agents';

  @override
  String get pageTitleKnowledge => 'Knowledge';

  @override
  String get pageTitleInternalRequirements => 'Internal Requirements';

  @override
  String get pageTitleProjects => 'Projects';

  @override
  String get pageTitleSessionAgents => 'Session Agents';

  @override
  String get pageTitleImportHooks => 'Import Hooks from Claude Code';

  @override
  String get pageTitleTermsOfUse => 'Terms of Use';

  @override
  String get pageTitleLockedElements => 'Locked Elements';

  @override
  String get pageTitleOpenRequirement => 'Open a Requirement';

  @override
  String get pageTitleModifySharedDefault => 'Modify Shared Default';

  @override
  String get pageTitlePasteMCPConfig => 'Paste an MCP Configuration';

  @override
  String get pageTitleImportBackup => 'Import Backup';

  @override
  String get pageTitleExportPackage => 'Export a Package';

  @override
  String get pageTitleBackup => 'Backup';

  @override
  String get pageTitleImportPackage => 'Import a Package';

  @override
  String get pageTitleFaults => 'Faults';

  @override
  String get pageTitleEditQueuedMessage => 'Edit Queued Message';

  @override
  String get pageTitleRegisteredWorkflows => 'Registered Workflows';

  @override
  String get pageTitleUseAgent => 'Use an Agent';

  @override
  String pageTitleEngineOf(String member) {
    return 'Engine for @$member';
  }

  @override
  String get pageTitleRejectClosure => 'Reject Closure';

  @override
  String get settingWritePermissions => 'Write Permissions';

  @override
  String get settingScheduledJobsApi => 'Scheduled Jobs API';

  @override
  String get settingApplyToAllAgents => 'Apply to all agents';

  @override
  String get settingCanAdministrateSystem => 'Can administer the system';

  @override
  String get settingBlocksRequester => 'Blocks the requester';

  @override
  String get settingAccessEntireFilesystem => 'Access to entire file system';

  @override
  String get descriptionWritePermissions =>
      'Reading files, searching, and consulting the web is always allowed. Here you decide what agents can modify. Applies to all.';

  @override
  String get descriptionScheduledJobsApi =>
      'For external schedulers (cron, keel): POST /projects/<name>/tasks with Bearer token. Loopback only.';

  @override
  String get descriptionLockedElements =>
      'What an agent cannot change or delete without asking your permission first. The lock is set from each item; here you see them all together.';

  @override
  String get labelLockedElements => 'Locked Elements';

  @override
  String get labelAboutKeel => 'About Keel';

  @override
  String get labelGlobal => 'global';

  @override
  String get labelWhatExecutes => 'What executes';

  @override
  String get labelChat => 'Chat';

  @override
  String get labelMap => 'Map';

  @override
  String get labelE2e => 'E2E';

  @override
  String get e2eEngineBinaryMissing =>
      'This Keel build does not include the keel-e2e engine. Rebuild Keel to include it.';

  @override
  String get labelEngine => 'ENGINE';

  @override
  String get labelTurns => 'TURNS';

  @override
  String get labelInput => 'INPUT';

  @override
  String get labelOutput => 'OUTPUT';

  @override
  String get labelCacheRead => 'CACHE READ';

  @override
  String get labelSecretsEnv => 'Secrets (env)';

  @override
  String get labelSource => 'Source';

  @override
  String get labelAssistant => 'Assistant';

  @override
  String labelCompactContext(int percent) {
    return 'Compact context ($percent%)';
  }

  @override
  String get labelRequired => 'Required';

  @override
  String get labelOptional => 'Optional';

  @override
  String get labelDiff => 'Diff';

  @override
  String get labelEdit => 'Edit';

  @override
  String get labelView => 'View';

  @override
  String get labelAdaptiveCapabilities => 'Adaptive Capabilities';

  @override
  String get labelMandatoryContext => 'Mandatory Context';

  @override
  String labelReplansLimit(int count) {
    return 'Replans limit: $count';
  }

  @override
  String labelReadVerifySubagents(int count) {
    return 'Read/verify subagents: $count';
  }

  @override
  String labelSharedAuditCycles(int count) {
    return 'Shared audit cycles: $count';
  }

  @override
  String labelAgentFor(String capability) {
    return 'Agent for \"$capability\"';
  }

  @override
  String get buttonNew => 'New';

  @override
  String get buttonRegisterSkill => 'Register skill';

  @override
  String get buttonCreateSkill => 'Create skill';

  @override
  String get buttonReplace => 'Replace';

  @override
  String get buttonImport => 'Import';

  @override
  String get buttonRegenerateToken => 'Regenerate token';

  @override
  String get buttonCheckAgain => 'Check again';

  @override
  String get settingChatGptCatalog => 'Catalog for ChatGPT desktop';

  @override
  String get chatPcContext =>
      'Keel opens your regular ChatGPT chat and shares this task, up to eight recent thread messages and four previous ChatGPT exchanges through Keel-PC.';

  @override
  String get chatPcWaiting => 'Waiting for a reply through Keel-PC.';

  @override
  String get chatPcReopen => 'Retry from Keel';

  @override
  String get chatPcAccess =>
      'For automatic sending, enable Keel in System Settings → Privacy & Security → Accessibility, then retry from Keel.';

  @override
  String get chatPcNoDraft =>
      'Keel could not find this draft with an enabled Send button. Check that you are signed in to ChatGPT, then retry here.';

  @override
  String get chatPcAlreadySent =>
      'Keel already attempted to send this turn. Its reply will appear here when Keel-PC receives it.';

  @override
  String get chatPcAutoMac =>
      'Automatic sending for this turn is available on macOS.';

  @override
  String get chatPcCopy => 'Copy chat instructions';

  @override
  String get chatPcDisconnected =>
      'Connect Keel-PC and allow writing to the chat workspace in GPT MCP settings.';

  @override
  String get chatProbePair => 'Pair ChatGPT test';

  @override
  String get chatProbeSend => 'Send a new test';

  @override
  String get chatProbeMessage => 'Message for the paired chat (optional)';

  @override
  String get chatProbeSendMessage => 'Send message';

  @override
  String get chatProbeMessageRead =>
      'The chat read your message. Waiting for its reply.';

  @override
  String get chatProbeInstructions =>
      'Keep these settings open. Add this server to your desktop client, open open_keel_probe in a regular chat and connect the view before sending the test.';

  @override
  String get chatProbePending => 'Waiting for the chat to collect the test';

  @override
  String get chatProbePicked =>
      'The component collected the test. Waiting for the model.';

  @override
  String get chatProbeRead =>
      'The client read the two numbers. Waiting for its answer.';

  @override
  String get chatProbeCompleted =>
      'Keel received the correct sum for this turn.';

  @override
  String get chatProbeExpired => 'The test is no longer active.';

  @override
  String get settingGptMcp => 'GPT MCP';

  @override
  String get descriptionGptMcp =>
      'ChatGPT works on this PC or on your server through keel-api, with every Keel tool. It only reaches the folders you grant here, and you approve what it asks for.';

  @override
  String get labelGptMcpNotStarted => 'GPT MCP is not running';

  @override
  String get messageGptMcpTokenMissing =>
      'Paste this PC\'s relay token into the secret GPT_MCP_RELAY_TOKEN_PC (Secrets) to connect.';

  @override
  String get labelGptMcpOff => 'Off: ChatGPT cannot reach this PC';

  @override
  String get labelGptMcpConnecting => 'On, connecting…';

  @override
  String get labelGptMcpConnected => 'On and connected';

  @override
  String get labelGptMcpChatUrl => 'ChatGPT connector';

  @override
  String get labelGptMcpRequests => 'Access requests';

  @override
  String get labelGptMcpFolders => 'Granted folders';

  @override
  String get messageGptMcpNoFolders =>
      'No folders yet: nothing is reachable until you add one.';

  @override
  String get labelGptMcpRead => 'Read';

  @override
  String get labelGptMcpWrite => 'Read and write';

  @override
  String get buttonGptMcpApprove => 'Approve';

  @override
  String get buttonGptMcpAddFolder => 'Add folder';

  @override
  String get labelGptMcpThisPc => 'This PC';

  @override
  String get labelGptMcpServer => 'Server';

  @override
  String labelGptMcpBrowseIn(String path) {
    return 'Folders in $path';
  }

  @override
  String get buttonGptMcpUp => 'Up';

  @override
  String get messageGptMcpNoSubfolders => 'No subfolders here.';

  @override
  String get labelGptMcpNone => 'No access';

  @override
  String get hintGptMcpNewFolder =>
      'New folder for GPT, inside the folder shown';

  @override
  String get buttonGptMcpCreateFolder => 'Create and grant';

  @override
  String get buttonGptMcpOpenPanel =>
      'Open the web panel (this PC and the server)';

  @override
  String get descriptionChatGptCatalog =>
      'Paste this into ChatGPT desktop so it can read and edit your catalog — skills, rules, workflows, projects, knowledge. It works on the catalog itself; it cannot open sessions or spend model credit. Keel has to be open.';

  @override
  String get messageCatalogBridgeNotRunning =>
      'The catalog is not being served from this window.';

  @override
  String get messageCatalogWorkerMissing =>
      'The worker is not built yet on this machine. Run scripts/build_catalog_mcp_worker.sh and check again.';

  @override
  String get messageCopiedToClipboard => 'Copied';

  @override
  String get buttonViewLocked => 'View locked…';

  @override
  String get buttonAskKeelAI => 'Ask Keel AI';

  @override
  String get buttonCreateManually => 'Create manually';

  @override
  String get buttonRename => 'Rename';

  @override
  String get buttonUngroupGroup => 'Ungroup';

  @override
  String get buttonRegisterSecret => 'Register secret';

  @override
  String get buttonLoadValue => 'Load value';

  @override
  String get buttonNewSession => 'New session';

  @override
  String get buttonChooseFolder => 'Choose folder';

  @override
  String get buttonReviewAgain => 'Review again';

  @override
  String get buttonDefineFormat => 'Define the format';

  @override
  String get buttonDocumentation => 'Documentation';

  @override
  String get buttonTestConnection => 'Test the connection';

  @override
  String get buttonRegisterMCP => 'Register MCP';

  @override
  String get buttonChoose => 'Choose…';

  @override
  String get buttonRegisterAgent => 'Register agent';

  @override
  String get buttonTest => 'Test';

  @override
  String get buttonOpenWithSystemApp => 'Open with system app';

  @override
  String get buttonReturnToAgentDefault => 'Return to agent default';

  @override
  String get buttonReview => 'Review';

  @override
  String get buttonRebuildAndReopen => 'Rebuild and reopen';

  @override
  String get buttonExport => 'Export…';

  @override
  String get buttonImportDots => 'Import…';

  @override
  String get buttonBackup => 'Backup';

  @override
  String get buttonBackupAndUpload => 'Backup and upload';

  @override
  String get buttonRestoreDots => 'Restore…';

  @override
  String get buttonBring => 'Bring';

  @override
  String get buttonInstall => 'Install';

  @override
  String get buttonAsk => 'Ask…';

  @override
  String get buttonClear => 'Clear';

  @override
  String get buttonView => 'View';

  @override
  String get buttonApproveChange => 'Approve change';

  @override
  String get buttonAddRule => 'Add rule';

  @override
  String get buttonAddKnowledge => 'Add knowledge';

  @override
  String get buttonApproveAndContinue => 'Approve and continue';

  @override
  String get buttonOpen => 'Open';

  @override
  String get buttonNewKnowledgeBase => 'New knowledge base';

  @override
  String get buttonContinuePlanning => 'Continue planning';

  @override
  String get buttonImplement => 'Implement';

  @override
  String get buttonRegister => 'Register';

  @override
  String get buttonReloadFromDisk => 'Reload from disk';

  @override
  String get buttonClose => 'Close';

  @override
  String get buttonReject => 'Reject';

  @override
  String get buttonAssignAndEvaluate => 'Take and evaluate';

  @override
  String get buttonGoToSession => 'Go to session';

  @override
  String get buttonRejectAndExplain => 'Reject and explain';

  @override
  String get messageNoSkillsRegistered =>
      'You haven\'t registered any skills yet.';

  @override
  String get messageNoToolsRegistered =>
      'You haven\'t registered any tools yet.';

  @override
  String get messageNoRulesRegistered =>
      'You haven\'t registered any rules yet.';

  @override
  String get messageApiNotRunning => 'The API is not running in this window.';

  @override
  String messageApiUrl(int port) {
    return 'URL: http://127.0.0.1:$port';
  }

  @override
  String messageApiToken(String token) {
    return 'Token: $token';
  }

  @override
  String get messageBoardNotFound => 'That board no longer exists.';

  @override
  String get messageNoBoardsYet => 'No boards yet';

  @override
  String get messageNoHooksRegistered =>
      'You haven\'t registered any hooks yet.';

  @override
  String get messageNoExternalMCPs =>
      'You haven\'t registered any external MCPs yet.';

  @override
  String get messageNoProjectsRegistered =>
      'You haven\'t registered any projects yet.';

  @override
  String get messageNoAgentsRegistered =>
      'You haven\'t registered any agents yet.';

  @override
  String get messageNoWorkflowsRegistered =>
      'You haven\'t registered any workflows yet.';

  @override
  String get messageNoneYet => 'None yet.';

  @override
  String get messageNoMoreAgentsToAdd => 'No more agents to add.';

  @override
  String messageCouldNotOpenImage(String error) {
    return 'Could not open the image: $error';
  }

  @override
  String get messageSessionNotFound => 'The session no longer exists.';

  @override
  String messageDrop(String name) {
    return 'Drop $name';
  }

  @override
  String get messageFileTooLarge => 'File is too large to show a diff.';

  @override
  String get messageAskYourAgent => 'Ask your agent something';

  @override
  String get messageNoKnowledgeBases => 'There are no knowledge bases yet.';

  @override
  String get messageBackupEmpty => 'The backup brings nothing applicable.';

  @override
  String get optionCommand => 'A command';

  @override
  String get optionRegisteredTool => 'A registered tool';

  @override
  String get optionGiveToKeelAI => 'Give it to Keel AI (the assistant)';

  @override
  String get optionIMaintainIt => 'I maintain it';

  @override
  String optionUseDefault(String role) {
    return 'Use default ($role)';
  }

  @override
  String get optionAnyMember => 'Any member';

  @override
  String get optionNewSession => 'New session';

  @override
  String get optionResumeParentSession => 'Resume parent session';

  @override
  String get optionProviderSubagent => 'Provider subagent';

  @override
  String get optionManualApproval => 'Manual approval';

  @override
  String optionAgentProvider(String provider) {
    return 'Agent\'s ($provider)';
  }

  @override
  String optionAgentEffort(String effort) {
    return 'Agent\'s ($effort)';
  }

  @override
  String get titleReadOnly => 'Read-only';

  @override
  String get titleRequiresIndependentAgent => 'Requires independent agent';

  @override
  String get subtitleReadOnly => 'Planners and auditors do not write.';

  @override
  String get linkWebsite => 'jhonacode.com';

  @override
  String get linkCommunity => 'Community on Discord';

  @override
  String get tooltipRegisterNew => 'Register new';

  @override
  String get tooltipImportPackage => 'Import a package';

  @override
  String get tooltipDismiss => 'Dismiss';

  @override
  String get messageNoHooksDescription =>
      'A hook is a command that runs at a point in a turn and that an agent cannot skip: it can stop a tool before use or react afterward. A rule asks; a hook guarantees.';

  @override
  String get labelLlmProviders => 'LLM PROVIDERS';

  @override
  String get labelOtherSecrets => 'OTHER SECRETS';

  @override
  String get suggestionIntro =>
      'I noticed things you ask for repeatedly — shall we turn them into global skills?';

  @override
  String suggestionDraftHeader(int count) {
    return 'Recurring instruction detected ($count times). Examples of what you asked for:\\n';
  }

  @override
  String get suggestionDraftFooter => 'Write the final instruction here:';

  @override
  String get formTitleRegisterAgent => 'Register agent';

  @override
  String get formTitleEditAgent => 'Edit registered agent';

  @override
  String get formLabelAgentName => 'Name (lowercase, no spaces, max 16)';

  @override
  String get formLabelAgentRole => 'Role';

  @override
  String get formLabelAgentRoleHint => 'What this agent does';

  @override
  String get formLabelSystemPrompt => 'System prompt';

  @override
  String get formLabelProvider => 'Provider (each with its own models)';

  @override
  String formLabelModel(String provider) {
    return 'Default model ($provider)';
  }

  @override
  String get formLabelEffort => 'Default effort';

  @override
  String get formMessageCanManageSystem => 'Can manage the system';

  @override
  String get formDescriptionManageSystem =>
      'Builder agent: receives the same creation tools as Keel AI (skills, rules, tools, agents, workflows, projects) in its 1:1 chats.';

  @override
  String get formDescriptionKeelAiHooks =>
      'Keel AI runs without hooks on purpose: it\'s who you ask to disable one that\'s stuck. What you assign here won\'t apply.';

  @override
  String get formDescriptionHooks =>
      'They run outside the model, so it can\'t skip them. The rules above are requested; these are enforced.';

  @override
  String get formDescriptionRoles =>
      'Roles your workflows ask for — pick one so this agent covers them:';

  @override
  String get formDescriptionRolesHelp =>
      'Workflow preflight looks for responsibles by this role.';

  @override
  String formConfirmDeleteAgent(Object name) {
    return 'The \"$name\" registration will be deleted. This doesn\'t affect chats you already had with this setup.';
  }

  @override
  String get formTitleDeleteAgent => 'Delete registered agent';

  @override
  String get tooltipEditAgent => 'Edit';

  @override
  String get tooltipExportAsPackage => 'Export as package';

  @override
  String get tooltipDeleteAgent => 'Delete';

  @override
  String get mapStateWaiting => 'Waiting for you';

  @override
  String get mapStateFailed => 'Failed';

  @override
  String get labelAskedFor => 'Asked for';

  @override
  String get labelHowReasons => 'How it reasons';

  @override
  String get statusLive => 'Live';

  @override
  String get labelWhatDid => 'What it did';

  @override
  String get labelWhatReturned => 'What it returned';

  @override
  String get labelTask => 'Task';

  @override
  String get labelWhatResolved => 'What it resolved';

  @override
  String get labelAskedAbout => 'Asked about';

  @override
  String get labelNumbers => 'Numbers';

  @override
  String get labelMemberOpened => 'Member who opened it';

  @override
  String placeholderWriteTo(String name) {
    return 'Write to @$name…';
  }

  @override
  String get messageNoReasoningVisible =>
      'Did not leave visible reasoning. With models that don\'t emit it, there\'s nothing to show here.';

  @override
  String get messageNodeNotResolution =>
      'This node is not part of a resolution case: it only speaks when consulted.';

  @override
  String get messageNoReasoningYet => 'No reasoning shown yet at this step.';

  @override
  String get messageNodeNotMember =>
      'This node is no longer a project member, so there\'s no one to write to.';

  @override
  String get messageNoConsultRecord =>
      'Not recorded which phrase was used to call it.';

  @override
  String get messageNoToolsOpened => 'No tools have been opened yet.';

  @override
  String messageSubagentWriteLocked(String parent) {
    return 'While running, you cannot write to a subagent: the CLI doesn\'t open that channel. What you write below goes to $parent, who opened it.';
  }

  @override
  String get formLabelHookName => 'Name';

  @override
  String get formHintHookScript =>
      'Also the name of the script that will be generated.';

  @override
  String get formLabelWhatHookDoes => 'What it does';

  @override
  String get formMessageNoEventFilter =>
      'This event doesn\'t filter: leave it empty.';

  @override
  String formHintEventFilter(String matcherHint) {
    return 'Empty = all. Examples: $matcherHint';
  }

  @override
  String get formDescriptionHookScope =>
      'Brief on purpose: a \"before tool use\" hook: if you reject it, it won\'t be called. A \"after\" one is rarer.';

  @override
  String get formLabelHookRules => 'Which rules does this hook enforce';

  @override
  String get formDescriptionHookRules =>
      'Changes nothing about what runs: just marks which of your rules are guaranteed and which are just asked.';

  @override
  String get formLabelWhenHookRuns => 'When it runs';

  @override
  String get formLabelWhatHookExecutes => 'What it executes';

  @override
  String get messageNoToolsRegisteredShort =>
      'You haven\'t registered any tools yet.';

  @override
  String get formDescriptionHookCode =>
      'Code travels in backups and can use the secrets you set up. If the admin doesn\'t allow write, a hook from disk won\'t restore on another machine.';

  @override
  String get formLabelHookTimeout => 'Timeout (seconds)';

  @override
  String get formDescriptionHookTimeout =>
      'Receives the event as JSON on stdin. Exiting with code 2 blocks.';

  @override
  String get pageTitleMachineTitle => 'Machine';

  @override
  String get messageDetectionNotIntegration =>
      'Detecting is not integrating: those that say \"no adapter\" are on your machine but Keel still doesn\'t know how to talk to them, and can\'t be asked to do it alone.';

  @override
  String get labelConsumption => 'Consumption · last 14 days';

  @override
  String get messageNoConsumptionYet =>
      'Nothing measured yet. History starts today: until now, the counters for each turn were read for the context percentage and thrown away, so there\'s no way to know what was spent where. History starts on the day this screen was installed.';

  @override
  String get labelCacheReadShort => 'CACHE READ';

  @override
  String get messageNoTokenCount =>
      'No measurement — its CLI doesn\'t report tokens';

  @override
  String labelCoresShort(int cores) {
    return '$cores cores';
  }

  @override
  String get messageNotInPath => 'Not in the PATH';

  @override
  String get formLabelWorkflowIntent => 'Intent and when it applies';

  @override
  String get formDescriptionWorkflowEngine =>
      'The engine decides the minimum nodes; you don\'t configure a chain of agents.';

  @override
  String labelMaxReplans(int count) {
    return 'Replan limit: $count';
  }

  @override
  String labelMaxSubagents(int count) {
    return 'Read/verify subagents: $count';
  }

  @override
  String labelMaxReviewCycles(int count) {
    return 'Shared audit cycles: $count';
  }

  @override
  String get formLabelWorkflowTitle => 'Visible title';

  @override
  String get formLabelWorkflowInstruction => 'Instruction';

  @override
  String get formLabelWorkflowActivation => 'Activation';

  @override
  String get formLabelWorkflowExecution => 'Execution';

  @override
  String get formDescriptionParentSessionKept =>
      'The parent session is kept and resumed.';

  @override
  String get formLabelWorkflowOwner => 'Owner';

  @override
  String get formDescriptionWorkflowOwner =>
      'The owner must be different from those who produced its dependencies.';

  @override
  String get formLabelWorkflowResponsible => 'Responsible for resolution';

  @override
  String get formDescriptionResponsible =>
      'A responsible integrates evidence and is the only writer.';

  @override
  String get workflowKindMigration => 'Migration';

  @override
  String labelAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get labelWeekdayShort => 'Mon, Tue, Wed, Thu, Fri, Sat, Sun';

  @override
  String messageRequirementTaken(String handle) {
    return 'Taken by @$handle';
  }

  @override
  String messageRequirementTask(String taskPath) {
    return 'Became a task: $taskPath';
  }

  @override
  String get messagePlanMode =>
      'Plan mode: propose how they would do it. To actually implement it, \"Take and evaluate\" opens a session.';

  @override
  String get messageRequirementAnswering => 'Answering…';

  @override
  String get messagePlanRequest => 'Ask for a plan — @ to call an agent';

  @override
  String get messageWriteHere => 'Write here — @ to ask an agent';

  @override
  String get messageRequirementClosed => 'The recipient asked for closure.';

  @override
  String get messageOnlyOriginCanClose =>
      'Only the side that opened it can close — they know if what they needed is there.';

  @override
  String get labelWithWorkflow => 'With which workflow to evaluate';

  @override
  String messageNewSessionOpenedWorkflow(String workflowName) {
    return 'Will open a new session in #$workflowName. Choose the row below for each role.';
  }

  @override
  String get formLabelWhatMissing => 'What\'s missing';

  @override
  String get bundleExportNothingYet => 'Nothing to export yet.';

  @override
  String get bundleSectionWhatItTakes => 'What it takes';

  @override
  String get bundleSectionWhatItBrings => 'What it brings';

  @override
  String get bundleSectionWhatRecipientSees => 'What the recipient will see';

  @override
  String get bundleSectionSecurityReview => 'Security review';

  @override
  String get bundleNoFindings => 'no findings';

  @override
  String bundleFindingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count findings',
      one: '1 finding',
    );
    return '$_temp0';
  }

  @override
  String bundleMissingNote(String list) {
    return 'This is named but doesn\'t exist on this side, so it won\'t travel:\n$list';
  }

  @override
  String bundleSecretsToCreateNote(String names) {
    return 'Whoever installs it will need to create these secrets with these names: $names. The values don\'t travel.';
  }

  @override
  String get actionImportPackage => 'Import a package';

  @override
  String get bundleImportIntro =>
      'A package brings an agent, a workflow or a skill with everything it needs to work: its skills, its rules, its tools, its hooks, its MCP servers and its documentation.';

  @override
  String get bundleImportSafetyNote =>
      'Nothing is installed before you see what it brings and what the review found.';

  @override
  String get actionChooseFile => 'Choose a file';

  @override
  String get bundleOrFromLink => 'or from a link';

  @override
  String get bundleLinkHint => 'https://…/keel-agent-flutter-expert.zip';

  @override
  String get actionBring => 'Bring';

  @override
  String get bundleDocumentsLabel => 'documents';

  @override
  String bundleSecretsRequiredNote(String names) {
    return 'It needs these secrets, which you have to create yourself with these names: $names. A package never brings values.';
  }

  @override
  String get actionInstall => 'Install';

  @override
  String bundleHighRiskAck(int count) {
    return 'I read the $count high-severity findings and want to install it anyway.';
  }

  @override
  String bundleAuditCleanNote(int count) {
    return 'I reviewed $count pieces of text and found nothing known. This isn\'t a guarantee: it only searches for what it knows to search for.';
  }

  @override
  String bundleRiskLevelLabel(String level) {
    return 'SEVERITY $level';
  }

  @override
  String get actionSaveAsPng => 'Save as PNG';

  @override
  String codeBlockLineCount(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$title · $_temp0';
  }

  @override
  String get semanticsOpenImageFullSize => 'Attached image, open at full size';

  @override
  String get tooltipOpenFullSize => 'Open at full size';

  @override
  String get messageImageUnavailable => 'Image unavailable';

  @override
  String get labelDeletedProject => 'deleted project';

  @override
  String labelOpenSince(String age) {
    return 'open for $age';
  }

  @override
  String get labelBlockingRequester => 'blocks whoever asks';

  @override
  String durationMinutesShort(int count) {
    return '$count min';
  }

  @override
  String durationHoursShort(int count) {
    return '$count h';
  }

  @override
  String durationDaysShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get messageTakenByYou => 'You took it';

  @override
  String get labelVerdict => 'VERDICT';

  @override
  String get tooltipPlanModeActive =>
      'Plan mode active: proposes instead of asserting';

  @override
  String messageNewRequirementSessionNote(String workflowName) {
    return 'It\'s going to open a new session in #$workflowName. Choose the row of agents that matches this request — evaluating a requirement is rarely the same as resolving a ticket.';
  }

  @override
  String get labelProjectNoLongerExists => 'a project that no longer exists';

  @override
  String get assistantWindowTitle => 'Assistant';

  @override
  String get buttonAskKeelAi => 'Ask Keel AI';

  @override
  String get buttonCreateByHand => 'Create by hand';

  @override
  String get buttonOverwriteAnyway => 'Overwrite anyway';

  @override
  String get hintAskAboutThisLine => 'Ask about this line…';

  @override
  String get hintQueuedMessage => 'Message that will be sent on the next turn';

  @override
  String get hintSessionName => 'Session name';

  @override
  String get labelCloseSession => 'Close session';

  @override
  String get labelDeleteIntegration => 'Delete integration';

  @override
  String get labelFileChanged => 'The file changed';

  @override
  String get labelGiveToKeelAi => 'Give it to Keel AI (the assistant)';

  @override
  String get labelHeadersKeyValue => 'Headers (KEY=value, one per line)';

  @override
  String get labelKnowledgeBaseAnswers => 'What this base answers';

  @override
  String labelModelWithProvider(String provider) {
    return 'Model ($provider)';
  }

  @override
  String get labelNoBoardsYet => 'No boards yet';

  @override
  String get labelNoSessionOpen => 'No session open';

  @override
  String get labelPasteBlockAsInDocs =>
      'Paste the block exactly as shown in the docs';

  @override
  String get labelPasteMcpConfig => 'Paste an MCP configuration';

  @override
  String get labelProjectPurpose => 'Purpose';

  @override
  String get labelRequirementContext =>
      'Context: what they did and why they need it';

  @override
  String get labelRequirementNeed => 'What is needed';

  @override
  String get labelRequirementTitle => 'Title';

  @override
  String get labelSessionAgents => 'Agents for this session';

  @override
  String get labelSpecification => 'Specification';

  @override
  String get labelTermsOfUse => 'Terms of use';

  @override
  String get labelWhichWorkflowRuns => 'Which workflow runs';

  @override
  String messageCloseSessionBody(String title) {
    return 'This deletes the thread of \"$title\" and the context the agents built up in it. The project stays the same, with its agents, rules, and documents.';
  }

  @override
  String messageDeleteIntegrationBody(String name) {
    return '\"$name\" gets deleted. Agents that had it assigned stop receiving its tools.';
  }

  @override
  String get messageFileChangedBody =>
      'This file was modified (for example, the agent edited it) since you opened this window. If you save now, you will overwrite that change with what you have here.';

  @override
  String get messageNoAgentsToAdd => 'No more registered agents to add';

  @override
  String get messageNoBoardsExplainer =>
      'A board is a small screen for triggering something against your own app: launch an offer, send yourself a push, hit an endpoint you\'re writing.\n\nThe fastest way is to ask a project agent for it: it reads your code and builds it on its own. It shows up in that project\'s Boards section.';

  @override
  String get messageNoExtraAgentsYet => 'None yet.';

  @override
  String get messageNoKnowledgeBasesYet => 'No knowledge base yet.';

  @override
  String get messageNoMcpServersRegistered => 'No external MCP registered yet.';

  @override
  String get messageSessionGone => 'The session no longer exists.';

  @override
  String get messageWhichWorkflowRunsNote =>
      'This session, and no other. A project does jobs of different kinds — building the task folder, resolving a ticket, evaluating a requirement — and each one wants a different row of agents.';

  @override
  String get sectionAddToSession => 'Add to this session';

  @override
  String get sectionProjectMembers => 'Project members (in every session)';

  @override
  String get sectionSessionOnly => 'Only in THIS session';

  @override
  String get tooltipAgentAnsweringThread =>
      'An agent is answering in the thread';

  @override
  String get tooltipGoToLatestMessage => 'Go to the most recent message';

  @override
  String get tooltipGuardrailsAutorun => 'Guardrails that run on their own';

  @override
  String get tooltipLegendMeaning => 'What each line means';

  @override
  String get tooltipNewConversation => 'New conversation';

  @override
  String get tooltipRefreshCatalog => 'Refresh catalog';

  @override
  String get tooltipRemoveFromSession => 'Remove from this session';

  @override
  String get tooltipRunsCommandsOnYourMachine =>
      'Runs commands on your machine';

  @override
  String get tooltipWorkingNow => 'Working now';

  @override
  String get workflowTitleTaskFormat => 'Build the task format';

  @override
  String get workflowTitleVerifyFormat => 'Verify format';

  @override
  String get workflowTitlePlanAndScope => 'Plan and scope';

  @override
  String get workflowTitleSingleEntryPoint => 'Design the single entry point';

  @override
  String get workflowTitleImplement => 'Implement with evidence';

  @override
  String get workflowTitleCodeAudit => 'Audit code';

  @override
  String get workflowTitleCodeCorrection => 'Fix code findings';

  @override
  String get workflowTitleTests => 'Create and adjust tests';

  @override
  String get workflowTitleTestAudit => 'Audit tests';

  @override
  String get workflowTitleTestCorrection => 'Fix test findings';

  @override
  String get workflowTitleDeviceE2e => 'End-to-end verification on device';

  @override
  String get workflowTitleVerification => 'Closing verification';

  @override
  String get workflowTitlePublishApproval => 'Approve publication';

  @override
  String get termsVersion => 'Version 1 — August 2026';

  @override
  String get termsSection1Title => '1. What Keel is';

  @override
  String get termsSection1Body =>
      'Keel is a desktop tool that works on top of the agent CLIs you already have installed on your machine. It works fully on your machine: there\'s no Keel account to create and no registration, and if you turn off the internet, Keel still opens.\n\nOptionally, you can connect it to your own Keel API — a server you run yourself — to see your nodes, queue tasks for them and follow what they report. Keel works the same without it.\n\nUsing Keel means accepting these terms. If you disagree with any of them, don\'t use it.';

  @override
  String get termsSection2Title => '2. Who owns it';

  @override
  String get termsSection2Body =>
      'Keel — its code, its design, its name, its documentation and everything that comes with it — is the intellectual property of Jhonatan Ortiz (JhonaCode), software engineer. All rights reserved.\n\nIt is not free or open-source software. It isn\'t distributed under MIT, Apache, BSD, GPL, or any other permissive license. Having a copy doesn\'t give you the right to use it: you need the author\'s written permission. The full text is in the LICENSE file.';

  @override
  String get termsSection3Title => '3. Only downloadable from jhonacode.com';

  @override
  String get termsSection3Body =>
      'The author exclusively reserves the right to distribute Keel. The ONLY authorized channel is jhonacode.com.\n\nRepublishing, mirroring, uploading to another site, including it in a package repository, an app store, a container image, or any other distribution channel — free or paid — is prohibited. Keel also can\'t be resold, rented, sublicensed, or offered as a service to third parties.';

  @override
  String get termsSection4Title => '4. Copies that didn\'t come from there';

  @override
  String get termsSection4Body =>
      'Any copy of Keel obtained outside jhonacode.com is unauthorized, and the author has no way of knowing what was done to it: it may have been modified, bundled with something else, or altered to do something Keel doesn\'t do.\n\nThe author isn\'t responsible for those copies or what they cause, and nothing they do can be attributed to the author. A build modified by a third party isn\'t Keel, even if it\'s called that. If what runs on your machine matters to you, download it from the official site.';

  @override
  String get termsSection5Title => '5. Keel doesn\'t ask for your data';

  @override
  String get termsSection5Body =>
      'It doesn\'t ask for your name, email, passwords, or any keys to work. Everything you set up — projects, agents, skills, tools, knowledge bases, chat threads, and settings — is stored on your own machine.\n\nIf you choose to connect to your own Keel API, you sign in to THAT server with its username, password and authenticator code. The password and the code are sent once and never stored; only the session\'s refresh token is kept, in a file only your user can read.\n\nYour secret values never leave in a backup: the backup only carries the names, so you know which ones to fill in on the other end. The scheduled-jobs API only listens on loopback, meaning it can\'t be reached from outside your machine.';

  @override
  String get termsSection6Title =>
      '6. The only thing that does leave your machine';

  @override
  String get termsSection6Body =>
      'If this build ships with a reporting channel configured, when something breaks it\'s sent to that channel: the error message, its trace, the Keel file where it happened, your team\'s name, and whether the build is development or production.\n\nIf you connect Keel to your own Keel API, what you do from its panel — signing in, reading your nodes, tasks and sessions, queuing a task, writing to the server\'s Keel AI — travels to that server, which is yours. Nothing goes there unless you sign in.\n\nNothing else is sent. Not your chat content, not your files, not your secrets, not what projects you have. The reporting channel serves one purpose: letting whoever maintains Keel know something failed.';

  @override
  String get termsSection7Title =>
      '7. Keel is a tool, and you\'re the one steering it';

  @override
  String get termsSection7Body =>
      'Keel launches agents with the permissions you give them, and those permissions can include full access to your disk. An agent can create, modify, and delete files, run commands, and make commits to your repositories.\n\nYou decide which permissions to grant, over which folders, and what you ask each agent to do. Keel executes those decisions; it doesn\'t make them for you and doesn\'t supervise them. The author isn\'t responsible for how you use the tool or for the consequences of what agents do following your instructions.';

  @override
  String get termsSection8Title =>
      '8. Your files are yours, and so are your backups';

  @override
  String get termsSection8Body =>
      'A tool that gives an agent access to your disk can end up with files lost, overwritten, or changed in a way you didn\'t want. That can happen through a Keel bug, an agent error, or an instruction of yours that turned out differently than you intended.\n\nKeeping backups of what matters to you is your responsibility. The author isn\'t liable for data loss or corruption.';

  @override
  String get termsSection9Title => '9. Not for critical uses';

  @override
  String get termsSection9Body =>
      'Keel isn\'t designed or tested for environments where a failure would put life, health, safety, or essential infrastructure at risk: medicine, aviation, transportation, energy, industrial control, or similar. Don\'t use it there.';

  @override
  String get termsSection10Title => '10. What doesn\'t depend on Keel';

  @override
  String get termsSection10Body =>
      'The agent CLIs and MCP servers you use are third-party. Each has its own terms, its own prices, and its own way of handling what you send it. Keel isn\'t responsible for them, for what they charge, for what they do with the information they receive, or for what they decide to change or discontinue.\n\nComplying with those services\' terms is on you.';

  @override
  String get termsSection11Title => '11. What you agree not to do';

  @override
  String get termsSection11Body =>
      'Not copy, modify, translate, or create derivative works of Keel.\nNot reverse-engineer, decompile, or disassemble it, except where the law imperatively allows it.\nNot circumvent or disable any technical protection measure.\nNot remove or hide authorship, copyright, or license notices.\nNot use Keel\'s or JhonaCode\'s name, logo, or image without written permission.\nNot use Keel or any part of it to train machine-learning models or artificial-intelligence systems.\nNot use Keel for anything illegal, or to infringe on third-party rights.';

  @override
  String get termsSection12Title =>
      '12. If your use causes a problem for the author';

  @override
  String get termsSection12Body =>
      'If a third party makes a claim over how you used Keel, or over what you did with what it produced, that claim is yours. You agree to keep the author free from any harm, expense, or liability arising from your use of the tool or from breaching these terms.';

  @override
  String get termsSection13Title => '13. No warranty';

  @override
  String get termsSection13Body =>
      'Keel is provided AS IS and AS AVAILABLE, without warranty of any kind, express or implied. There\'s no guarantee it will run without errors or interruptions, that it will be available, that it will be compatible with your equipment or tools, or that it will serve any particular purpose.';

  @override
  String get termsSection14Title => '14. How far liability goes';

  @override
  String get termsSection14Body =>
      'To the extent the law allows, the author isn\'t liable for indirect, incidental, special, or consequential damages, nor for lost profits, data loss, lost work time, or business interruption, even if advised of that possibility.\n\nIf liability is nonetheless found, its total limit will be what you paid for Keel in the twelve months prior to the event, which in practice is zero: Keel isn\'t sold, and donations aren\'t payment for the software.';

  @override
  String get termsSection15Title => '15. Donations';

  @override
  String get termsSection15Body =>
      'If Keel is useful to you and you want to support the work, it\'s appreciated. It\'s entirely voluntary.\n\nA donation is exactly that and nothing more: it isn\'t a purchase, it isn\'t a license, it doesn\'t grant the right to use the software without permission, it doesn\'t include support, it doesn\'t give priority on anything, it doesn\'t create any obligation from the author to the donor, and it isn\'t refunded.';

  @override
  String get termsSection16Title => '16. When permission ends';

  @override
  String get termsSection16Body =>
      'Any use outside what\'s authorized immediately and without notice ends all permission granted. A previously granted permission may also be revoked. Upon termination, you must stop using Keel and delete any copies you have.\n\nThe sections on ownership, liability, warranty, and indemnity remain in effect after that.';

  @override
  String get termsSection17Title => '17. If any clause doesn\'t hold';

  @override
  String get termsSection17Body =>
      'If a court declares any part of these terms invalid or unenforceable, the rest remains in force, and that part is interpreted as closely as possible to its original intent.\n\nThe author not exercising a right at some point doesn\'t mean giving it up. There\'s no partnership, employment, franchise, or representation of any kind between Keel and you.';

  @override
  String get termsSection18Title => '18. Governing law';

  @override
  String get termsSection18Body =>
      'These terms are governed by the laws of the author\'s country of residence, and any dispute is submitted to the competent courts of that place.';

  @override
  String get termsSection19Title => '19. These terms can change';

  @override
  String get termsSection19Body =>
      'If they change, the version that applies is the one this screen shows. Continuing to use Keel after a change means you accept it.';

  @override
  String get termsSection20Title => '20. Contact';

  @override
  String get termsSection20Body =>
      'To request permission for a use, donate, report something, or any other inquiry: jhonacode.com';

  @override
  String get messageWriteToAgent => 'Write something to your agent';

  @override
  String skillAlreadyExists(String name) {
    return 'The skill \"$name\" already existed, I reused it.';
  }

  @override
  String ruleAlreadyExists(String name) {
    return 'The rule \"$name\" already existed, I reused it.';
  }

  @override
  String toolAlreadyExists(String name) {
    return 'The tool \"$name\" already existed, I reused it.';
  }

  @override
  String skillCreated(String name) {
    return 'I created the skill \"$name\".';
  }

  @override
  String ruleCreated(String name) {
    return 'I created the rule \"$name\".';
  }

  @override
  String handleReserved(String handle) {
    return 'The handle \"$handle\" is reserved.';
  }

  @override
  String get keelAiModifyBlocked =>
      'Keel AI requested to modify a locked element.';

  @override
  String formEditEntity(Object entity) {
    return 'Edit $entity';
  }

  @override
  String formRegisterEntity(Object entity) {
    return 'Register $entity';
  }

  @override
  String get formName => 'Name';

  @override
  String get formEnvironmentVariableName => 'Environment variable name';

  @override
  String get formWorkingDirectory => 'Working directory';

  @override
  String get formChoose => 'Choose…';

  @override
  String get formSave => 'Save';

  @override
  String get formCreate => 'Create';

  @override
  String get formGlobalSkill => 'Global skill';

  @override
  String get formGlobalSkillDescription =>
      'All agents receive it on every turn without assigning it.';

  @override
  String get formSkillContent => 'Content (instructions to inject)';

  @override
  String get formToolDescription =>
      'Description for the agent: what it does, when to use it, and what each positional argument means';

  @override
  String get formStoredValue => 'Value loaded  ••••••••';

  @override
  String get formNewValueKeepCurrent => 'New value (empty = keep current)';

  @override
  String get formValue => 'Value';

  @override
  String get formValueDescription =>
      'It never passes through a model. It is injected as a credential only into the provider, tool, or MCP that declares it.';

  @override
  String get formBoardDescription =>
      'The fastest option is to ask a project agent: it reads your code or OpenAPI and builds it. Use this to refine it or write it yourself.';

  @override
  String get formWorkflowName => 'Name';

  @override
  String get formWorkflowCaseType => 'Case type';

  @override
  String get formRequiredRules => 'Required rules';

  @override
  String get formRequiredKnowledgeBases => 'Required knowledge bases';

  @override
  String get formCommaSeparatedNames => 'Names separated by commas.';

  @override
  String get validationNameRequired => 'Name is required.';

  @override
  String validationMaxCharacters(Object count) {
    return 'Maximum $count characters.';
  }

  @override
  String get validationNoSpaces => 'Spaces are not allowed.';

  @override
  String get validationLowercaseOnly => 'Use lowercase letters only.';

  @override
  String get validationBoardKey =>
      'Use lowercase letters, numbers, and \"_\", starting with a letter (max. 32).';

  @override
  String get assistantWelcomeTitle => 'I am Keel AI';

  @override
  String get assistantWelcomeDescription =>
      'I can register any of these for you in the conversation. Tap an example to try it.';

  @override
  String get assistantExampleProject =>
      'Create a project to review PRs with two agents.';

  @override
  String get assistantExampleAgent =>
      'Register a security reviewer agent and assign it the skill you just created.';

  @override
  String get assistantExampleWorkflow =>
      'Create a workflow for bugs with implementation and a review gate.';

  @override
  String get assistantExampleSkill =>
      'Create a skill with this project\'s style rules.';

  @override
  String get assistantExampleRule =>
      'Add a rule that forbids obvious comments in the code.';

  @override
  String get labelEnabled => 'Enabled';

  @override
  String get labelDisabled => 'Disabled';

  @override
  String get navAssistantTooltip => 'Keel AI assistant';

  @override
  String get navRegisteredAgents => 'Registered agents';

  @override
  String get navTestBoards => 'Test boards';

  @override
  String get navMcpIntegrations => 'MCP integrations';

  @override
  String get navKnowledge => 'Knowledge';

  @override
  String get navMachine => 'Machine';

  @override
  String get navBackup => 'Backup';

  @override
  String get navSettings => 'Settings';

  @override
  String get mapLaneBack => 'back';

  @override
  String get mapLaneForward => 'forward';

  @override
  String get mapLaneDelegate => 'delegate';

  @override
  String get mapViewQuery => 'View the full query';

  @override
  String get mapZoomOut => 'Zoom out  ⌘−';

  @override
  String get mapZoomIn => 'Zoom in  ⌘+';

  @override
  String get mapFit => 'Fit everything on screen  ⌘0';

  @override
  String get mapFollow => 'Follow the node taking its turn';

  @override
  String get mapHelp => 'drag = pan · ⌘ + scroll = zoom';

  @override
  String get mapEmptyTitle => 'This project has no nodes to map yet';

  @override
  String get mapEmptyDescription =>
      'Add members and a workflow. The map opens with the roster in place, idle, before anything runs.';

  @override
  String get chatCreateSession => 'Create a session to get started';

  @override
  String get chatAskForPlan => 'Ask for a plan…';

  @override
  String chatSessionPrompt(Object project) {
    return 'What do you need in this #$project session?';
  }

  @override
  String chatMessagePrompt(Object project) {
    return 'Message to #$project';
  }

  @override
  String get chatStop => 'Stop';

  @override
  String get chatQueue => 'Queue for later';

  @override
  String get chatSend => 'Send';

  @override
  String get chatSessionsCreatedByButton =>
      'Sessions are created with the \"New session\" button.';

  @override
  String get chatRunsPreflight =>
      'The workflow preflight runs in this session.';

  @override
  String get chatQueueHelp =>
      'You can queue messages, schedule them for the end of the turn, or interrupt and send them now.';

  @override
  String get chatWorkflowHelp =>
      'The workflow coordinates the graph. Write whenever you want to correct the course; it is recorded on the active node.';

  @override
  String get chatReferencesHelp =>
      'References: / directories · @ agents · \$ skills and rules · # knowledge';

  @override
  String get labelNoOpenSession => 'No session open';

  @override
  String labelSessionTitle(Object title) {
    return 'Session: $title';
  }

  @override
  String labelContextUsage(Object percent) {
    return 'context $percent%';
  }

  @override
  String assistantLegacyBlocked(Object names) {
    return 'The automatic block was not executed: it tried to change locked elements ($names). Use the MCP tools with change_intent and change_reason to request permission.';
  }

  @override
  String assistantSkillExists(Object name) {
    return 'The skill \"$name\" already existed; I reused it.';
  }

  @override
  String assistantSkillCreated(Object name, Object suffix) {
    return 'I created the skill \"$name\"$suffix.';
  }

  @override
  String assistantRuleExists(Object name) {
    return 'The rule \"$name\" already existed; I reused it.';
  }

  @override
  String assistantRuleCreated(Object name) {
    return 'I created the rule \"$name\".';
  }

  @override
  String assistantToolExists(Object name) {
    return 'The tool \"$name\" already existed; I reused it.';
  }

  @override
  String assistantToolCreated(Object name, Object runtime) {
    return 'I created the tool \"$name\" ($runtime).';
  }

  @override
  String assistantAgentCreated(Object details, Object handle) {
    return 'I registered @$handle.$details';
  }

  @override
  String assistantAgentUpdated(Object details, Object handle) {
    return 'I updated @$handle.$details';
  }

  @override
  String assistantWorkflowCreated(Object kind, Object name) {
    return 'I created the workflow \"$name\" ($kind).';
  }

  @override
  String assistantProjectCreated(Object name) {
    return 'I created the project \"$name\".';
  }

  @override
  String updateAvailable(Object version) {
    return 'New version $version available. Click to download.';
  }

  @override
  String get readingInstalledVersion => 'Reading installed version';

  @override
  String reviewVersion(Object version) {
    return 'Keel $version. Click to check.';
  }

  @override
  String get faultsLabel => 'Faults';

  @override
  String get faultsNone => 'Nothing broken — all clear';

  @override
  String get faultsOne => '1 unseen fault';

  @override
  String faultsMany(Object count) {
    return '$count unseen faults';
  }

  @override
  String get machineUpdateAvailable => 'A new Keel version is available';

  @override
  String get machineStatus => 'Services, usage, and machine status';

  @override
  String get machineOneWork => '1 job in progress';

  @override
  String machineManyWork(Object count) {
    return '$count jobs in progress';
  }

  @override
  String get backupBusy => 'Backing up';

  @override
  String get backupLabel => 'Backup';

  @override
  String get backupSaving => 'Writing the backup without interrupting you';

  @override
  String get backupReady => 'Backup is current and uploaded remotely';

  @override
  String get mapLegend => 'Legend';

  @override
  String get fileTypeImages => 'Images';

  @override
  String get chatFilterSystem => 'system';

  @override
  String get chatFilterSubagents => 'subagents';

  @override
  String get chatFilterAll => 'all';

  @override
  String chatStepLabel(Object title) {
    return 'step: $title';
  }

  @override
  String get chatNoticeWarningTitle => 'Warning';

  @override
  String get chatNoticeFailureTitle => 'Failure';

  @override
  String get chatNoticeInfoTitle => 'Note';

  @override
  String chatRetryStep(Object title) {
    return 'Retry «$title»';
  }

  @override
  String get buttonDeleteAgent => 'Delete agent';

  @override
  String deleteAgentConfirmation(Object name) {
    return '\"$name\" and its chat history will be deleted.';
  }

  @override
  String get emptyProjectsHint =>
      'None yet. Create one so multiple agents can work on the same repo.';

  @override
  String get emptyAgentsHint =>
      'None open. Use a registered agent to talk to it directly, without a project.';

  @override
  String get filesystemAccessTitle => 'Give access to the entire file system';

  @override
  String filesystemAccessBody(Object name) {
    return '\"$name\" will be able to read and write in any folder on the computer, not only your user folder.';
  }

  @override
  String get filesystemAccessGrant => 'Give access';

  @override
  String get filesystemAccessEnabledTooltip =>
      'Has access to the entire file system (click to remove it)';

  @override
  String get filesystemAccessGrantTooltip =>
      'Give access to the entire file system';

  @override
  String get noOpenRequirements => 'No open requirements in either direction.';

  @override
  String get labelSubagents => 'subagents';

  @override
  String get useAgentTitle => 'Use an agent';

  @override
  String get filesystemAccessSubtitle =>
      'This is decided here, not when registering the agent: the same agent can have different permissions depending on where you use it.';

  @override
  String get chatHintStreaming => 'It will be sent when the turn ends…';

  @override
  String get chatHintPlan => 'Ask for a plan…';

  @override
  String get chatHintMessage => 'Write a message…';

  @override
  String get noAgentsTitle => 'No agents registered yet';

  @override
  String get noAgentsDescription =>
      'Register one to make it available everywhere: for direct conversations, projects, and workflow steps that find agents by role.';

  @override
  String get sidebarSectionProjects => 'Projects';

  @override
  String get sidebarSectionSessions => 'Sessions';

  @override
  String get sidebarSectionStatus => 'Status';

  @override
  String get sidebarSectionLooseAgents => 'LOOSE AGENTS';

  @override
  String get sidebarTooltipManageAgents => 'Register or edit agents';

  @override
  String get sidebarTooltipUseAgent => 'Use a registered agent';

  @override
  String get sidebarTooltipManageProjects => 'Manage projects';

  @override
  String get sidebarTooltipNewProject => 'New project';

  @override
  String get sidebarHintProjectName => 'Project name';

  @override
  String get sidebarTooltipReadOnlyProject => 'I do not maintain it: read-only';

  @override
  String get sidebarTooltipOneSessionWorking => 'One session working';

  @override
  String sidebarTooltipSessionsWorking(int count) {
    return '$count sessions working';
  }

  @override
  String get sidebarSectionBoards => 'Boards';

  @override
  String get sidebarNewBoard => 'New board';

  @override
  String get sidebarTooltipDeleteBoard => 'Delete board';

  @override
  String get sidebarSectionRequirements => 'REQUIREMENTS';

  @override
  String get sidebarTooltipAllRequirements => 'All requirements';

  @override
  String get sidebarTooltipOpenRequirement => 'Open a requirement';

  @override
  String get sidebarRequirementsEmpty =>
      'None. They show up here when one project needs something from another.';

  @override
  String get panelTitleInProgress => 'WORKFLOW IN PROGRESS';

  @override
  String get panelNoWorkflowSelected =>
      'This project has no workflow selected.';

  @override
  String panelProgressOf(int done, int active) {
    return '$done of $active';
  }

  @override
  String panelReviewCycles(int done) {
    return 'audits $done';
  }

  @override
  String get panelSectionSkills => 'Skills';

  @override
  String get panelSectionRules => 'Rules';

  @override
  String get panelSectionKnowledge => 'Knowledge and documentation';

  @override
  String get panelAddRule => 'Add rule';

  @override
  String get panelAddKnowledge => 'Add knowledge';

  @override
  String get panelAddToProject => 'Add to this project';

  @override
  String get panelRemoveFromProject => 'Remove from this project';

  @override
  String get panelRequiredByWorkflow => 'Required by the workflow';

  @override
  String get panelMissingBlocksPreflight => 'Missing: blocks the preflight';

  @override
  String get panelActivateOptional => 'Activate this optional capability';

  @override
  String get panelChangeDefaultRole => 'Change the workflow default role';

  @override
  String get panelApproveAndContinue => 'Approve and continue';

  @override
  String panelNoAgentForRole(Object role) {
    return 'no agent for $role';
  }

  @override
  String panelConsultedTo(Object names) {
    return 'consulted $names';
  }

  @override
  String panelCoverageMatrix(int resolved, int total) {
    return 'matrix $resolved/$total';
  }

  @override
  String get panelChangeSharedDefault => 'Change the shared default';

  @override
  String panelUseDefaultRole(Object role) {
    return 'Use default ($role)';
  }

  @override
  String get panelStateDone => 'ready';

  @override
  String get panelStateCurrent => 'now';

  @override
  String get panelStatePending => 'pending';

  @override
  String get panelStateBlocked => 'blocked';

  @override
  String get panelStateAvailable => 'available';

  @override
  String get panelStateNotRequired => 'not required';

  @override
  String get panelExecutorNewSession => 'new session';

  @override
  String get panelExecutorResumeParent => 'resumes parent session';

  @override
  String get panelExecutorSubagent => 'subagent / external fallback';

  @override
  String get panelExecutorManualApproval => 'requires manual approval';

  @override
  String get nodeKindTriage => 'Triage and contract';

  @override
  String get nodeKindImpact => 'End-to-end impact';

  @override
  String get nodeKindImplementation => 'Implementation';

  @override
  String get nodeKindVerification => 'Verification';

  @override
  String get mapNodeYou => 'you';

  @override
  String get mapNodeEnd => 'end';

  @override
  String get mapChipConsultation => 'consultation';

  @override
  String get mapChipSubagent => 'subagent';

  @override
  String get mapCountEnter => 'open';

  @override
  String get mapCalloutAsked => 'asked for';

  @override
  String get mapCalloutReturned => 'returned';

  @override
  String get mapCalloutCut => 'cut off';

  @override
  String get mapCalloutAnswered => 'answered';

  @override
  String get mapCalloutResolved => 'resolved';

  @override
  String get mapCalloutThinking => 'thinking';

  @override
  String get mapLegendOpensSubagent => 'opens a subagent';

  @override
  String get mapLegendSubagentReturned => 'the subagent returned';

  @override
  String get subagentPhaseWorking => 'working';

  @override
  String get turnPhaseWorking => 'working…';

  @override
  String get mapLegendForward => 'advances one step';

  @override
  String get mapLegendBack => 'consults another node';

  @override
  String get mapLegendAnswer => 'answers that consultation';

  @override
  String get mapLegendSpawn => 'registered it';

  @override
  String get mapLegendFinish => 'final delivery';

  @override
  String get mapLegendFailed => 'cut off';

  @override
  String get mapLegendUntraveled => 'not travelled';

  @override
  String get subagentPhaseThinking => 'thinking';

  @override
  String get subagentPhaseWriting => 'writing';

  @override
  String get subagentPhaseDone => 'finished';

  @override
  String get subagentPhaseFailed => 'failed';

  @override
  String get turnPhaseThinking => 'thinking…';

  @override
  String get turnPhaseWriting => 'writing…';

  @override
  String threadAdaptiveResolution(Object workflow) {
    return '$workflow · adaptive resolution';
  }

  @override
  String get threadBackToOwner => 'back to the owner';

  @override
  String threadNextNode(Object node) {
    return 'next $node';
  }

  @override
  String threadConsultOf(Object name) {
    return 'consultation from $name';
  }

  @override
  String panelAgentForNode(Object title) {
    return 'Agent for \"$title\"';
  }

  @override
  String panelOverrideScope(Object project) {
    return 'This override only affects #$project. The node stores the concrete agent once the preflight passes.';
  }

  @override
  String panelSharedChangeScope(Object workflow) {
    return 'This changes the workflow \"$workflow\" in every project. Concrete overrides are preserved.';
  }

  @override
  String get subagentPhaseUnconfirmed => 'result unconfirmed';

  @override
  String get sessionAwaitingOutput => 'Awaiting provider output…';

  @override
  String get sessionTurnOpen => 'Turn open';

  @override
  String get permissionGateTitle => 'Asking permission to continue';

  @override
  String get permissionDeny => 'Deny';

  @override
  String get permissionAllowOnce => 'Allow once';

  @override
  String get permissionAllowAlways => 'Always allow';

  @override
  String get settingCodex => 'Codex';

  @override
  String get descriptionCodexSettings =>
      'Codex runs inside its sandbox and never asks on its own: what Claude Code decides with its permission prompts, Codex decides here, for all its turns.';

  @override
  String get codexAskPermission => 'Ask before commands and edits';

  @override
  String get codexAskPermissionHelp =>
      'Keel shows the card (once, always or deny) and the turn waits for your answer.';

  @override
  String get codexNetworkAccess => 'Network inside the sandbox';

  @override
  String get codexNetworkAccessHelp =>
      'Without network, pub get, npm install or git push fail inside Codex.';

  @override
  String get codexFullDiskAccess => 'Full disk access';

  @override
  String get codexFullDiskAccessHelp =>
      'Lets it write outside the project folder. A chat can turn it on just for itself.';

  @override
  String get keelApiRailTooltipOff =>
      'Keel API — optional. Keel works fully on this machine; sign in to reach your own server.';

  @override
  String keelApiRailTooltipConnected(Object host, Object username) {
    return 'Connected to $host as $username';
  }

  @override
  String get keelApiRailTooltipEnded =>
      'Your Keel API session ended. Sign in again.';

  @override
  String get keelApiPanelTitle => 'Keel API';

  @override
  String get keelApiTabAccount => 'Account';

  @override
  String get keelApiTabNodes => 'Nodes';

  @override
  String get keelApiTabTasks => 'Tasks';

  @override
  String get keelApiTabSessions => 'Sessions';

  @override
  String get keelApiIntro =>
      'Keel works fully on this machine. Connecting it to your own Keel API is optional: it shows the nodes enrolled with it, lets you queue tasks for them and follow what they report.';

  @override
  String get keelApiSignInFirst => 'Sign in on the Account tab to see this.';

  @override
  String get keelApiRefresh => 'Refresh';

  @override
  String get keelApiServerLabel => 'Server';

  @override
  String get keelApiUsernameLabel => 'Username';

  @override
  String get keelApiPasswordLabel => 'Password';

  @override
  String get keelApiCodeLabel => 'Authenticator code';

  @override
  String get keelApiSignIn => 'Sign in';

  @override
  String get keelApiSignOut => 'Sign out';

  @override
  String keelApiSignedInAs(Object username) {
    return 'Signed in as $username';
  }

  @override
  String keelApiServerValue(Object host) {
    return 'Server: $host';
  }

  @override
  String keelApiDeviceValue(Object device) {
    return 'This machine: $device';
  }

  @override
  String get keelApiCredentialsNote =>
      'The password and the code are sent once and never stored. Only the session\'s refresh token is kept, in a file only your user can read.';

  @override
  String get keelApiFailureNotSignedIn => 'Sign in to your Keel API first.';

  @override
  String get keelApiFailureInvalidServer =>
      'Write the full https:// address of your Keel API, without a path.';

  @override
  String get keelApiFailureUnauthorized =>
      'Wrong username, password or code, or the session ended. Sign in again.';

  @override
  String get keelApiFailureForbidden => 'This session cannot do that.';

  @override
  String get keelApiFailureBadRequest => 'The server refused the request.';

  @override
  String get keelApiFailureNotFound => 'That no longer exists on the server.';

  @override
  String get keelApiFailureConflict =>
      'That conflicts with what the server already has.';

  @override
  String get keelApiFailureRateLimited =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String get keelApiFailureServer =>
      'The server could not answer. Try again in a moment.';

  @override
  String get keelApiFailureNetwork =>
      'Could not reach the server. Check the address and your network.';

  @override
  String get keelApiFailureUnexpected =>
      'The server answered something Keel cannot read.';

  @override
  String get keelApiFailureNoOnlineNode => 'No node is online to take it.';

  @override
  String get keelApiFailureStalled =>
      'No node took the request in a minute. Check that keel-server is running.';

  @override
  String get keelApiFailureNodeFailed => 'The node could not complete it.';

  @override
  String get keelApiFailureStorage =>
      'This machine could not keep the session with owner-only permissions, so it was not kept.';

  @override
  String get keelApiNodesEmpty => 'No node has enrolled with this server yet.';

  @override
  String get keelApiNodeOnline => 'online';

  @override
  String get keelApiNodeOffline => 'offline';

  @override
  String keelApiNodeLastSeen(Object when) {
    return 'last seen $when';
  }

  @override
  String get keelApiNodeChat => 'Chat with its Keel AI';

  @override
  String get keelApiTasksEmpty => 'No tasks here.';

  @override
  String get keelApiNewTask => 'New task';

  @override
  String get keelApiFilterAll => 'All';

  @override
  String get keelApiStatusTodo => 'Queued';

  @override
  String get keelApiStatusEvaluating => 'Evaluating';

  @override
  String get keelApiStatusInProgress => 'In progress';

  @override
  String get keelApiStatusPaused => 'Paused';

  @override
  String get keelApiStatusDone => 'Done';

  @override
  String get keelApiStatusCancelled => 'Cancelled';

  @override
  String get keelApiCancelTask => 'Cancel task';

  @override
  String get keelApiAnyNode => 'any node';

  @override
  String get keelApiTaskTypeLabel => 'Type';

  @override
  String get keelApiTaskTypeHint => 'for example scan_tickets or deploy.run';

  @override
  String get keelApiTaskNodeLabel => 'Node';

  @override
  String get keelApiTaskNoOnlineNodes =>
      'No node is online right now. A task can only go to a node that is online.';

  @override
  String get keelApiTaskProjectLabel => 'Project (optional)';

  @override
  String get keelApiTaskPayloadLabel => 'Payload (JSON)';

  @override
  String get keelApiTaskCreate => 'Create task';

  @override
  String get keelApiDraftMissingType => 'Write the task type.';

  @override
  String get keelApiDraftPayloadNotObject =>
      'The payload has to be a JSON object.';

  @override
  String get keelApiDraftNodeNotOnline => 'Choose a node that is online.';

  @override
  String get keelApiTaskSummary => 'Result';

  @override
  String get keelApiTaskError => 'Error';

  @override
  String get keelApiTaskEvents => 'What the node reported';

  @override
  String get keelApiTaskNoEvents => 'The node has not reported anything yet.';

  @override
  String get keelApiEventMessage => 'Message';

  @override
  String get keelApiEventYou => 'You';

  @override
  String get keelApiEventStep => 'Step';

  @override
  String get keelApiEventDecisionOpened => 'Approval requested';

  @override
  String get keelApiEventDecisionAnswered => 'Approval answered';

  @override
  String get keelApiEventActionApplied => 'Change applied';

  @override
  String get keelApiEventActionFailed => 'Change failed';

  @override
  String get keelApiSessionsEmpty => 'No node is reporting anything right now.';

  @override
  String get keelApiGroupWaiting => 'Waiting on you';

  @override
  String get keelApiGroupActive => 'Active sessions';

  @override
  String get keelApiGroupWork => 'Deploys, jobs and other work';

  @override
  String get keelApiGroupFinished => 'Finished or failed';

  @override
  String get keelApiKindSession => 'Session';

  @override
  String get keelApiKindKeelAi => 'Keel AI';

  @override
  String get keelApiKindLaunch => 'Launch';

  @override
  String get keelApiKindDeploy => 'Deploy';

  @override
  String get keelApiKindJob => 'Job';

  @override
  String get keelApiKindTool => 'Tool';

  @override
  String get keelApiKindClone => 'Clone';

  @override
  String get keelApiKindWork => 'Work';

  @override
  String get keelApiAutoApprove => 'approves by itself';

  @override
  String keelApiChatTitle(Object node) {
    return 'Keel AI on $node';
  }

  @override
  String get keelApiChatNoServer =>
      'No keel-server is online. You can write when one comes back.';

  @override
  String get keelApiChatServerLabel => 'Server';

  @override
  String get keelApiChatNew => 'New conversation';

  @override
  String get keelApiChatHint => 'Write to Keel AI on the server';

  @override
  String get keelApiChatAnswering => 'Keel AI is answering…';

  @override
  String get keelApiChatStop => 'Stop';

  @override
  String get keelApiChatSend => 'Send';

  @override
  String get keelApiChatEmpty =>
      'This conversation runs on the server\'s Keel AI, not on this machine.';

  @override
  String get keelApiOpenTask => 'Open';

  @override
  String get keelThisPcTitle => 'This PC as a node';

  @override
  String get keelThisPcIntro =>
      'Connected as a node, this PC takes work from your Keel API (sessions in its projects, messages, answers) and reports what they do. Its token is kept in a file only your user can read.';

  @override
  String get keelThisPcConnect => 'Connect this PC as a node';

  @override
  String get keelThisPcDisconnect => 'Disconnect';

  @override
  String get keelThisPcStatusOff => 'Not connected';

  @override
  String get keelThisPcStatusConnecting => 'Connecting…';

  @override
  String get keelThisPcStatusOn => 'Connected as a node';

  @override
  String get keelThisPcStatusFailed => 'Enrolled, but not running';

  @override
  String get keelThisPcStatusDisconnecting => 'Disconnecting…';

  @override
  String keelThisPcNodeId(Object id) {
    return 'Node: $id';
  }

  @override
  String keelThisPcLastPoll(Object result) {
    return 'Last task check: $result';
  }

  @override
  String keelThisPcLastReport(Object result) {
    return 'Last status report: $result';
  }

  @override
  String get keelThisPcNotYet => 'not yet';

  @override
  String keelThisPcTasksTaken(Object count) {
    return 'Tasks taken: $count';
  }

  @override
  String get keelThisPcKeelAiOn =>
      'Keel AI: on — chat with it from the Keel app';

  @override
  String get keelThisPcKeelAiOff => 'Keel AI: not running on this PC';

  @override
  String get keelThisPcAutoApprove => 'Sessions with Accept all';

  @override
  String get keelThisPcRecent => 'Recent activity';

  @override
  String get keelThisPcProblemTokenNotStored =>
      'This machine could not keep the node\'s token with permissions for your user only, so this PC was not connected.';

  @override
  String get keelThisPcProblemNotStarted =>
      'The node is enrolled but could not start on this PC. Disconnect it and connect it again.';

  @override
  String get keelThisPcProblemUnlinkNotConfirmed =>
      'This PC stopped taking tasks, but the server did not confirm it removed the node.';

  @override
  String get keelThisPcPairOpen => 'Connect with a code';

  @override
  String get keelThisPcPairTitle => 'Connect with a code';

  @override
  String get keelThisPcPairIntro =>
      'In the Keel app, open «Conectar otro nodo» › «Mac o PC» and type here the code it shows you. It expires in ten minutes and works once. This PC does not need to be signed in.';

  @override
  String get keelThisPcPairCodeLabel => '6-digit code';

  @override
  String get keelThisPcPairSubmit => 'Connect';

  @override
  String get keelThisPcProblemPairingCodeMalformed =>
      'Type the six digits of the code the Keel app shows.';

  @override
  String get keelThisPcProblemPairingCodeRefused =>
      'The code is not valid or has expired. Ask the Keel app for a new one.';

  @override
  String get settingLaya => 'Laya';

  @override
  String get descriptionLayaSettings =>
      'Your Laya decision engine (secrets LAYA_URL and LAYA_API_KEY). You can always use it from the app.';

  @override
  String get layaForAgents => 'Laya for agents';

  @override
  String get layaForAgentsHelp =>
      'Agents get the ask_laya tool to validate concrete, closed questions. Off: only you use it.';

  @override
  String get settingRea => 'REA';

  @override
  String get descriptionReaSettings =>
      'The REA analyzer (reverse engineering, captures and fidelity checks). It runs commands and writes, so agents only get it when you turn it on.';

  @override
  String get reaForAgents => 'REA for agents';

  @override
  String get reaForAgentsHelp =>
      'On: the rea workflow\'s steps and the agents assigned the rea MCP get it. Off: no turn has it.';

  @override
  String get dockToolKeelAi => 'Keel AI  ⌘⇧A';

  @override
  String get dockToolFlow => 'Flow status  ⌘⇧F';

  @override
  String get dockKeelAiTitle => 'Keel AI';

  @override
  String get dockFlowTitle => 'Flow';

  @override
  String get dockConversations => 'Conversations';

  @override
  String get conversationDelete => 'Delete conversation';

  @override
  String conversationDeleteConfirmation(String label) {
    return '\"$label\" and all its messages will be deleted. This can\'t be undone.';
  }

  @override
  String get dockOpenWindow => 'Open in its own window';

  @override
  String get dockContextTooltip =>
      'What Keel AI is looking at; remove it to ask without context';

  @override
  String get dockRemoveContext => 'Remove context';

  @override
  String get dockFlowPickSession => 'Switch session';

  @override
  String get dockNeedsPermission => 'Needs you · permission';

  @override
  String get dockNeedsDecision => 'Needs you · decision (answer in the chat)';

  @override
  String get dockNeedsApproval => 'Needs you · approval';

  @override
  String get dockNeedsPlan => 'Needs you · plan ready';

  @override
  String get dockPlanReady => 'The plan is ready to implement.';

  @override
  String get dockAllowOnce => 'Allow once';

  @override
  String get dockAllowSession => 'Always for this session';

  @override
  String get dockDeny => 'Deny';

  @override
  String get dockImplementPlan => 'Implement';

  @override
  String get dockKeepPlanning => 'Keep planning';

  @override
  String get dockFlowEmptyTitle => 'This session isn’t running a workflow';

  @override
  String get dockFlowEmptyBody =>
      'Agents answer in the thread one by one. Pick a workflow from the session composer to plan, implement, audit and deliver with a step per agent.';

  @override
  String get dockFlowNoSessionTitle => 'No session open';

  @override
  String get dockFlowNoSessionBody =>
      'Open a project session to see how its flow is going.';

  @override
  String dockFlowStepsOf(int done, int total) {
    return '$done of $total steps';
  }

  @override
  String get dockFlowRunning => 'running';

  @override
  String get dockFlowWaiting => 'waiting for you';

  @override
  String get dockFlowIdle => 'paused';

  @override
  String get dockFlowFinished => 'finished';

  @override
  String dockFlowSpent(String amount) {
    return '$amount spent';
  }

  @override
  String dockFlowAudits(int count) {
    return '$count audits';
  }

  @override
  String dockFlowRecoveries(int count) {
    return '$count recoveries';
  }

  @override
  String get dockFlowActivate => 'Activate';

  @override
  String get dockFlowStepOptions => 'Step options';

  @override
  String get dockFlowChangeAgent => 'Change this step\'s agent';

  @override
  String get dockFlowTuneModel => 'Tune model and effort';

  @override
  String get dockFlowRecovering => 'recovering';

  @override
  String get dockFlowSkills => 'Skills';

  @override
  String get dockFlowRules => 'Rules on this session';

  @override
  String get dockFlowKnowledge => 'Knowledge';

  @override
  String dockFlowPreflightBlocked(String reason) {
    return 'Preflight blocked: $reason';
  }

  @override
  String dockFlowUseDefaultRole(String role) {
    return 'Use the default ($role)';
  }

  @override
  String get sidebarAddSession => '+ New session';

  @override
  String sidebarCount(int count) {
    return '$count';
  }

  @override
  String get sidebarGroupEmpty =>
      'Empty: drag a project here, or right-click a project › Move to this group.';

  @override
  String get sidebarGroupNameHint => 'Group name';

  @override
  String get sidebarGroups => 'Groups';

  @override
  String get sidebarGroupTooltip =>
      'Click: fold · double-click: rename · right-click: more options';

  @override
  String get sidebarLooseAgents => 'Loose agents';

  @override
  String get sidebarMenuClose => 'Close';

  @override
  String get sidebarMenuDelete => 'Delete…';

  @override
  String get sidebarMenuDeleteLocked => 'Delete (locked in the catalog)';

  @override
  String get sidebarMenuEdit => 'Edit…';

  @override
  String sidebarMenuMoveTo(String group) {
    return 'Move to “$group”';
  }

  @override
  String get sidebarMenuNewGroupWith => 'New group with this project';

  @override
  String get sidebarMenuOpen => 'Open';

  @override
  String get sidebarMenuRemoveGroup => 'Remove the group (projects stay loose)';

  @override
  String get sidebarMenuRename => 'Rename';

  @override
  String sidebarMenuUngroupFrom(String group) {
    return 'Take out of “$group”';
  }

  @override
  String sidebarMoreProjects(int count) {
    return '+ $count more';
  }

  @override
  String sidebarPlanProgress(int done, int total) {
    return '$done/$total';
  }

  @override
  String sidebarRunningNow(int count) {
    return 'Running now · $count';
  }

  @override
  String sidebarRunningSessionTooltip(String project, String session) {
    return '$project · $session';
  }

  @override
  String get sidebarSearchHint => 'Search projects';

  @override
  String get sidebarSearchNoMatches => 'No project or session matches.';

  @override
  String get sidebarSearchShortcut => '⌘K';

  @override
  String sidebarTabBoards(int count) {
    return 'Boards $count';
  }

  @override
  String sidebarTabSessions(int count) {
    return 'Sessions $count';
  }

  @override
  String sidebarTabStatusPercent(int percent) {
    return 'Status $percent%';
  }

  @override
  String sidebarTabStatusProblems(int count) {
    return 'Status $count';
  }

  @override
  String get sidebarTooltipNewGroup => 'New group';

  @override
  String sidebarTooltipStatusProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checks failed',
      one: '1 check failed',
    );
    return '$_temp0';
  }

  @override
  String get usageCredits => 'Credits';

  @override
  String get usageInUse => 'in use';

  @override
  String get usageKeyLimit => 'Key';

  @override
  String get usageNoAccounts => 'No account with usage yet';

  @override
  String usageNoDataSince(String time) {
    return 'no data since $time';
  }

  @override
  String get usageReading => 'Reading accounts…';

  @override
  String usageResets(String times) {
    return 'resets $times';
  }

  @override
  String get usageSession => 'Session';

  @override
  String usageSpent(String used, String limit) {
    return '$used/$limit';
  }

  @override
  String get usageTitle => 'Plan usage';

  @override
  String get usageTooltipOpenMachine => 'Open Machine to switch accounts';

  @override
  String usageUntil(String time) {
    return 'until $time';
  }

  @override
  String get usageWeek => 'Week';

  @override
  String chatThoughtFor(int n) {
    return 'Thought for $n s';
  }

  @override
  String get chatReasoning => 'Reasoning';

  @override
  String get chatThinking => 'Thinking…';

  @override
  String chatLiveElapsed(String status, int seconds) {
    return '$status $seconds s';
  }

  @override
  String chatLiveDetail(String elapsed, String detail) {
    return '$elapsed · $detail';
  }

  @override
  String get chatCopy => 'Copy';

  @override
  String get chatCopied => 'Copied';

  @override
  String get chatRegenerate => 'Regenerate';

  @override
  String get chatRetry => 'Retry';

  @override
  String get chatDeleteMessage => 'Delete message';

  @override
  String get chatAttach => 'Attach';

  @override
  String get chatTriggerAgent => '@ agent';

  @override
  String get chatTriggerDirectory => '/ directory';

  @override
  String get chatTriggerSkill => '\$ skill';

  @override
  String chatModelEffort(String model, String effort) {
    return '$model · $effort';
  }

  @override
  String get keelAiDefaults => 'Keel AI defaults';

  @override
  String get keelAiDefaultsDescription => 'Used for new Keel AI conversations.';

  @override
  String get keelAiDefaultsNoProviders =>
      'No installed provider or configured API key was found.';

  @override
  String get keelAiDefaultsNoModels => 'This provider did not list any models.';

  @override
  String get keelAiDefaultsAutomatic => 'Automatic';

  @override
  String get chatModelAndEffortTooltip => 'Model and effort';

  @override
  String get chatProvider => 'Provider';

  @override
  String get chatModel => 'Model';

  @override
  String get chatEffort => 'Effort';

  @override
  String get chatAskAnything => 'Ask anything';

  @override
  String get chatEmptyTitle => 'What do you want to change?';

  @override
  String chatEmptyContext(String agent) {
    return 'You are talking to $agent.';
  }

  @override
  String get chatEmptySuggestionExplain => 'Explain what this project does';

  @override
  String get chatEmptySuggestionReview => 'Review the latest changes';

  @override
  String get chatEmptySuggestionNext => 'Propose the next step';

  @override
  String get chatOutcomeGo => 'GO';

  @override
  String get chatOutcomeNoGo => 'NO-GO';

  @override
  String get chatOutcomeDone => 'Done';

  @override
  String get chatOutcomeFailed => 'Failed';

  @override
  String get chatOutcomeBlocked => 'Blocked';

  @override
  String get chatOutcomeNeedsUser => 'Needs you';

  @override
  String get chatOutcomeNeedsPermission => 'Needs permission';

  @override
  String get chatOutcomeInProgress => 'In progress';

  @override
  String chatStepResultLines(int n) {
    return 'Step result · $n lines ›';
  }

  @override
  String chatSessionPlaceholder(String project) {
    return 'Message #$project · changes the course of the flow';
  }

  @override
  String get chatSessionHint =>
      'Recorded on the active step · ⌘L to switch to Keel AI';

  @override
  String get chatCopyLink => 'Copy link';

  @override
  String get chatLinkCopied => 'Link copied';

  @override
  String get chatFilterThread => 'Filter the thread';

  @override
  String get chatOnBehalf => 'Keel AI · on your behalf';

  @override
  String get outcomePanelTitle => 'Step result';

  @override
  String get outcomeSummary => 'Summary';

  @override
  String get outcomeQuestion => 'Question';

  @override
  String get outcomeFiles => 'Files';

  @override
  String get outcomeArtifacts => 'Artifacts';

  @override
  String outcomeNext(String step) {
    return 'Next: $step';
  }

  @override
  String get outcomeCopyBlock => 'Copy block';

  @override
  String get outcomeCopied => 'Block copied';

  @override
  String get settingAppTextSize => 'Text size';

  @override
  String get settingAppTextSizeHint =>
      'Enlarges the whole app from today’s size. ⌘+ and ⌘− change it too.';

  @override
  String get textSizeNormal => 'Normal';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeLarger => 'Larger';

  @override
  String get settingChatTextSize => 'Chat text size';

  @override
  String get dockToolAutomode => 'Automode: Linear and GitHub tickets';

  @override
  String get automodeTitle => 'Automode';

  @override
  String automodeWaiting(int count) {
    return '$count waiting';
  }

  @override
  String get automodeRefresh => 'Check now';

  @override
  String get automodeAdd => 'Add watcher';

  @override
  String get automodeEmptyTitle => 'No watchers';

  @override
  String get automodeEmptyBody =>
      'Add a Linear or GitHub watcher: Keel brings the tickets assigned to you with the tags you choose and leaves them here waiting for «Start work». It only reads them.';

  @override
  String get automodeSourceLinear => 'Linear';

  @override
  String get automodeSourceGithub => 'GitHub';

  @override
  String get automodeSourceTasks => 'Tasks';

  @override
  String get automodeProject => 'Keel project to work them in';

  @override
  String get automodeLinearProject => 'Linear team (none = all)';

  @override
  String get automodeGithubRepo => 'GitHub repo';

  @override
  String get automodeLabels => 'Team or repo labels (none = all)';

  @override
  String get automodeAutoStart =>
      'Automatic: take tickets without waiting for your approval, within the maximum at a time';

  @override
  String get automodeAuto => 'Auto';

  @override
  String get automodeSave => 'Save';

  @override
  String get automodeCancel => 'Cancel';

  @override
  String get automodePause => 'Pause';

  @override
  String get automodeResume => 'Resume';

  @override
  String get automodePaused => 'paused';

  @override
  String get automodeRemove => 'Remove watcher';

  @override
  String get automodeStart => 'Start work';

  @override
  String get automodeDismiss => 'Dismiss';

  @override
  String get automodeNoneWaiting => 'Nothing waiting.';

  @override
  String get automodeStarted => 'Done';

  @override
  String get automodePolling => 'Checking…';

  @override
  String automodeLastPoll(String time) {
    return 'Checks every 5 min · last $time';
  }

  @override
  String get automodeNeverPolled => 'Checks every 5 min';

  @override
  String get automodeErrProject => 'Pick the Keel project to work them in.';

  @override
  String get automodeErrRepo => 'Write the repo as owner/repo.';

  @override
  String get automodeSearchPick => 'Search and pick…';

  @override
  String get automodeWorking => 'Working';

  @override
  String get automodeQueued => 'Queued';

  @override
  String get automodeUnqueue => 'Remove from queue';

  @override
  String get automodeStopped => 'Stopped, no PR detected';

  @override
  String get automodeRequeue => 'Back to queue';

  @override
  String automodeParallel(int working, int max) {
    return 'Working $working of $max at a time';
  }

  @override
  String get automodeParallelLess => 'Fewer tickets at a time';

  @override
  String get automodeParallelMore => 'More tickets at a time';

  @override
  String get automodeStates => 'Linear states (pick the team first)';

  @override
  String get automodeAllOpenStates => 'All open';

  @override
  String get automodeEdit => 'Edit';

  @override
  String get automodeLabelsMatchAll =>
      'Must have every label (otherwise one is enough)';

  @override
  String get catalogFilterAll => 'All';

  @override
  String get catalogFilterE2e => 'With e2e';

  @override
  String get catalogFilterLocked => 'Locked';

  @override
  String catalogCount(int shown, int total) {
    return '$shown of $total';
  }

  @override
  String catalogSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String catalogSkills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skills',
      one: '1 skill',
    );
    return '$_temp0';
  }

  @override
  String get catalogResponsible => 'Owner';

  @override
  String get catalogStepsLabel => 'Steps';

  @override
  String get catalogSkillsLabel => 'Skills';

  @override
  String get catalogRulesLabel => 'Rules';

  @override
  String get catalogGatesLabel => 'Gates';

  @override
  String catalogNoResultsTitle(String query) {
    return 'Nothing matches «$query»';
  }

  @override
  String get catalogNoResultsBody =>
      'Searches the name, the description and what is assigned. Clear the search or change the filter.';

  @override
  String get catalogEmptyBody =>
      'Create the first one with +, or import a package.';

  @override
  String get catalogLock => 'Lock';

  @override
  String get catalogUnlock => 'Unlock';

  @override
  String get catalogSearchWorkflows => 'Search by name, skill or description';

  @override
  String get workflowAnyMember => 'any member';

  @override
  String get workflowDeleteTitle => 'Delete workflow';

  @override
  String workflowDeleteBody(String name) {
    return 'The workflow «$name» will be deleted and its assignments, default, overrides and session references cleaned up in every project. History and cases already built are kept.';
  }

  @override
  String get workflowKindGeneral => 'General';

  @override
  String get workflowKindBug => 'Bug';

  @override
  String get workflowKindRoadmap => 'Task format';

  @override
  String get workflowGateAnalysis => 'Clean analysis';

  @override
  String get workflowGateFocusedTests => 'Focused tests';

  @override
  String get workflowGateCompatibility => 'Compatibility';

  @override
  String get workflowGateRegression => 'Regression';

  @override
  String get agentSearchHint => 'Search by name, role, skill or rule';

  @override
  String agentRuleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rules',
      one: '1 rule',
    );
    return '$_temp0';
  }

  @override
  String get agentRoleLabel => 'Role';

  @override
  String get agentModelLabel => 'Model';

  @override
  String agentModelEffort(String model, String effort) {
    return '$model · $effort effort';
  }

  @override
  String get skillSearchHint => 'Search by name or description';

  @override
  String get skillFilterAll => 'All';

  @override
  String get skillFilterGlobal => 'Global';

  @override
  String get skillFilterUnused => 'Unused';

  @override
  String get skillFilterLocked => 'Locked';

  @override
  String skillAgentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
    );
    return '$_temp0';
  }

  @override
  String skillWorkflowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workflows',
      one: '1 workflow',
    );
    return '$_temp0';
  }

  @override
  String get skillUnused => 'unused';

  @override
  String get skillGlobalTooltip => 'Global: every agent gets it';

  @override
  String get skillUsedByLabel => 'Used by';

  @override
  String get skillInWorkflowsLabel => 'In workflows';

  @override
  String get skillDeleteTitle => 'Delete skill';

  @override
  String skillDeleteBody(String name) {
    return 'The skill «$name» will be deleted. Agents that had it assigned will stop receiving its instructions.';
  }

  @override
  String get ruleSearchHint => 'Search by name or content';

  @override
  String get ruleFilterAll => 'All';

  @override
  String get ruleFilterWithHook => 'With hook';

  @override
  String get ruleFilterLocked => 'Locked';

  @override
  String ruleAgentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
    );
    return '$_temp0';
  }

  @override
  String get ruleHook => 'hook';

  @override
  String get ruleEnforcedByLabel => 'Enforced by';

  @override
  String ruleEnforcedByHook(String name) {
    return '✓ hook $name';
  }

  @override
  String ruleHookWhere(String event, String matcher) {
    return '($event on $matcher)';
  }

  @override
  String get ruleHeldByLabel => 'Assigned to';

  @override
  String get ruleDeleteTitle => 'Delete rule';

  @override
  String ruleDeleteBody(String name) {
    return 'The rule «$name» will be deleted. Agents that had it assigned will stop receiving its instructions.';
  }

  @override
  String get hookSearchHint => 'Search by name, event or command';

  @override
  String get hookFilterActive => 'Active';

  @override
  String get hookFilterPaused => 'Paused';

  @override
  String get hookFilterGlobal => 'Global';

  @override
  String hookOnMatcher(String matcher) {
    return 'on $matcher';
  }

  @override
  String get hookOnlyClaude => 'Claude only';

  @override
  String get hookPaused => 'paused';

  @override
  String hookEnforces(String rules) {
    return 'enforces $rules';
  }

  @override
  String hookAgentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
    );
    return '$_temp0';
  }

  @override
  String hookProjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return '$_temp0';
  }

  @override
  String hookAgentsAndProjects(String agents, String projects) {
    return '$agents and $projects';
  }

  @override
  String get hookUnassigned => 'unassigned';

  @override
  String get hookEventLabel => 'Event';

  @override
  String get hookCommandLabel => 'Command';

  @override
  String get hookEnforcesLabel => 'Enforces';

  @override
  String get hookScopeLabel => 'Scope';

  @override
  String hookEventWhen(String event, String matcher) {
    return '$event, when the tool matches $matcher';
  }

  @override
  String hookRunsTool(String name) {
    return 'the tool $name';
  }

  @override
  String get hookScopeGlobal => 'global (every agent)';

  @override
  String get hookPause => 'Pause';

  @override
  String get hookResume => 'Enable';

  @override
  String get hookDeleteTitle => 'Delete hook';

  @override
  String hookDeleteBodyUnassigned(String name) {
    return 'The hook «$name» will be deleted. Nobody has it assigned.';
  }

  @override
  String hookDeleteBodyAssigned(String name, String attached) {
    return 'The hook «$name» will be deleted and removed from $attached. What it was stopping can happen again.';
  }

  @override
  String get toolSearchHint => 'Search by name or description';

  @override
  String get toolFilterAll => 'All';

  @override
  String get toolFilterLocked => 'Locked';

  @override
  String get toolRuntimeLabel => 'Runtime';

  @override
  String get toolCodeLabel => 'Code';

  @override
  String get toolSecretsLabel => 'Secrets';

  @override
  String get toolUsedByLabel => 'Used by';

  @override
  String get toolInHooksLabel => 'In hooks';

  @override
  String get toolDeleteTitle => 'Delete tool';

  @override
  String toolDeleteBody(String name) {
    return 'The tool «$name» will be deleted. Agents that had it assigned will no longer be able to run it.';
  }

  @override
  String ruleHookEvent(String event) {
    return '($event)';
  }

  @override
  String get ruleEmptyBody => 'Create the first one with +.';

  @override
  String get toolEmptyBody => 'Create the first one with +.';

  @override
  String get elapsedNow => 'just now';

  @override
  String elapsedMinutes(int count) {
    return '$count min ago';
  }

  @override
  String elapsedHours(int count) {
    return '$count h ago';
  }

  @override
  String elapsedDays(int count) {
    return '$count d ago';
  }

  @override
  String get mcpSearchHint => 'Search integrations';

  @override
  String get mcpFilterAll => 'All';

  @override
  String get mcpFilterInstalled => 'Installed';

  @override
  String get mcpFilterAvailable => 'Available';

  @override
  String get mcpFilterFailing => 'Failing';

  @override
  String get mcpCatalogDisclaimer =>
      'Catalog entries are a convenience, not a promise: third-party server commands and URLs change without notice. Each one links its official docs and everything stays editable; if one is outdated, paste the server\'s own config and that one wins.';

  @override
  String get mcpPasteConfig => 'Paste config';

  @override
  String get mcpRegisterByHand => 'Register by hand';

  @override
  String mcpGroupInstalled(int count) {
    return 'Installed · $count';
  }

  @override
  String mcpGroupAvailable(String category) {
    return 'Available · $category';
  }

  @override
  String get mcpNothingInstalled =>
      'None yet. Pick one below, or paste the config published by the server you want to use.';

  @override
  String mcpUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
      zero: 'not assigned to any agent',
    );
    return '$_temp0';
  }

  @override
  String get mcpProbing => 'testing…';

  @override
  String get mcpProbeNever => 'not tested';

  @override
  String mcpProbeOk(String ago) {
    return 'answered $ago';
  }

  @override
  String mcpProbeFailed(String error) {
    return 'not responding: $error';
  }

  @override
  String mcpProbeOkDetail(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tools',
      one: '1 tool',
    );
    return 'responds · $_temp0 · $ago';
  }

  @override
  String get mcpTransportLabel => 'Transport';

  @override
  String get mcpStatusLabel => 'Status';

  @override
  String get mcpToolsLabel => 'Tools';

  @override
  String get mcpUsedByLabel => 'Used by';

  @override
  String get mcpCredentialsLabel => 'Credentials';

  @override
  String get mcpConfigLabel => 'Configuration';

  @override
  String get mcpDocsLabel => 'Documentation';

  @override
  String get mcpAuthNone => 'no credential';

  @override
  String get mcpAuthToken => 'token';

  @override
  String get mcpAuthOauth => 'OAuth';

  @override
  String get mcpAuthFile => 'authorize';

  @override
  String get mcpCategoryWork => 'Work and team';

  @override
  String get mcpCategoryData => 'Data and cloud';

  @override
  String get mcpCategoryCode => 'Code and docs';

  @override
  String get mcpCategoryBrowser => 'Browser and design';

  @override
  String get secretsSearchHint => 'Search secrets';

  @override
  String get secretsFilterPending => 'Pending';

  @override
  String get secretsFilterProviders => 'LLM providers';

  @override
  String get secretsGroupProviders => 'LLM providers';

  @override
  String get secretsGroupOthers => 'Others';

  @override
  String secretsCount(int shown, int total, int pending) {
    String _temp0 = intl.Intl.pluralLogic(
      pending,
      locale: localeName,
      other: ' · $pending pending',
      one: ' · 1 pending',
      zero: '',
    );
    return '$shown of $total$_temp0';
  }

  @override
  String get secretsPending => 'pending';

  @override
  String get secretsPendingHint => 'No value: not injected until you load it';

  @override
  String get secretsLoaded => 'loaded';

  @override
  String get secretsLoadValue => 'Load value';

  @override
  String get projectsSearchHint => 'Search projects';

  @override
  String get projectsFilterRunning => 'With a running session';

  @override
  String get projectsEmptyBody => 'Create the first one with +.';

  @override
  String get projectsReadOnly => 'read only';

  @override
  String projectsAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
    );
    return '$_temp0';
  }

  @override
  String projectsSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String get projectsRunning => 'session running';

  @override
  String get projectsPathLabel => 'Path';

  @override
  String get projectsRepoLabel => 'Repo';

  @override
  String get projectsWorkflowsLabel => 'Workflows';

  @override
  String get projectsHooksLabel => 'Hooks';

  @override
  String get projectsKnowledgeLabel => 'Knowledge bases';

  @override
  String get boardsSearchHint => 'Search boards';

  @override
  String get boardsFilterFailing => 'Failing';

  @override
  String boardsGroup(String project, int count) {
    return '#$project · $count';
  }

  @override
  String get boardsRunsCommands =>
      'Runs commands on your machine, not just HTTP';

  @override
  String boardsFields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields',
      one: '1 field',
    );
    return '$_temp0';
  }

  @override
  String boardsActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions',
      one: '1 action',
    );
    return '$_temp0';
  }

  @override
  String get boardsNoRuns => 'no runs';

  @override
  String get boardsLastRun => 'last run';

  @override
  String get boardsRunOk => 'OK';

  @override
  String get boardsRunFailed => 'failed';

  @override
  String get boardsFieldsLabel => 'Fields';

  @override
  String get boardsActionsLabel => 'Actions';

  @override
  String get boardsRunsLabel => 'Recent runs';

  @override
  String boardsRunsSummary(int total, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total',
      one: '1',
      zero: 'no runs',
    );
    String _temp1 = intl.Intl.pluralLogic(
      failed,
      locale: localeName,
      other: ' · $failed failed',
      one: ' · 1 failed',
      zero: '',
    );
    return '$_temp0$_temp1';
  }

  @override
  String get requirementsSearchHint => 'Search requirements';

  @override
  String get requirementsFilterOpen => 'Open';

  @override
  String get requirementsFilterAnswered => 'Answered';

  @override
  String get requirementsFilterClosed => 'Closed';

  @override
  String get requirementsEmptyTitle => 'No requirements yet';

  @override
  String requirementsRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get requirementsDeletedProject => '(deleted project)';

  @override
  String get requirementsFromLabel => 'From';

  @override
  String get requirementsToLabel => 'To';

  @override
  String get requirementsContextLabel => 'Context';

  @override
  String get requirementsThreadLabel => 'Thread';

  @override
  String get requirementsTaskLabel => 'Task';

  @override
  String get requirementsOpenThread => 'Open thread';

  @override
  String get requirementsNoThread => 'no messages yet';

  @override
  String requirementsThreadSummary(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$_temp0 · last one $ago';
  }

  @override
  String get requirementsStatusOpen => 'open';

  @override
  String get requirementsStatusTaken => 'taken';

  @override
  String get requirementsStatusInProgress => 'in progress';

  @override
  String get requirementsStatusAnswered => 'answered';

  @override
  String get requirementsStatusClosed => 'closed';

  @override
  String get requirementsStatusCancelled => 'cancelled';

  @override
  String get requirementsStatusExternal => 'external';

  @override
  String get locksSearchHint => 'Search locked items';

  @override
  String get locksFilterSystem => 'System';

  @override
  String locksIntro(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'There are $count locked items. An agent that wants to change or delete them has to ask your permission first, saying what it will change and why.',
      one:
          'There is 1 locked item. An agent that wants to change or delete it has to ask your permission first, saying what it will change and why.',
      zero:
          'Nothing locked yet. A lock does not stop you: it stops the tools — an agent that wants to change or delete a locked item has to ask your permission first, saying what it will change and why.',
    );
    return '$_temp0';
  }

  @override
  String locksGroup(String kind, int count) {
    return '$kind · $count';
  }

  @override
  String locksLockedAgo(String ago) {
    return 'locked $ago';
  }

  @override
  String get locksSystemMeta =>
      'fixed: it is what makes locking or unlocking through a tool also ask your permission';

  @override
  String get locksKindSkill => 'Skills';

  @override
  String get locksKindRule => 'Rules';

  @override
  String get locksKindTool => 'Tools';

  @override
  String get locksKindAgent => 'Agents';

  @override
  String get locksKindWorkflow => 'Workflows';

  @override
  String get locksKindProject => 'Projects';

  @override
  String get locksKindHook => 'Hooks';

  @override
  String get locksKindMcpServer => 'MCP integrations';

  @override
  String get locksKindKnowledgeBase => 'Knowledge bases';

  @override
  String get locksKindBoard => 'Boards';

  @override
  String get locksKindSecret => 'Secrets';

  @override
  String get locksKindRegistry => 'Lock registry';

  @override
  String get knowledgeSearchHint => 'Search the bases';

  @override
  String get knowledgeSyncAll => 'Update all bases';

  @override
  String get knowledgeEditBase => 'Edit base';

  @override
  String get knowledgeSyncGit => 'Update (git pull)';

  @override
  String get knowledgeRescan => 'Rescan the folder';

  @override
  String get knowledgeSourceGit => 'Git repo';

  @override
  String get knowledgeSourceLocal => 'Local folder';

  @override
  String knowledgeDocs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count docs',
      one: '1 doc',
    );
    return '$_temp0';
  }

  @override
  String get knowledgeEmpty =>
      'No knowledge bases yet. Create one with +: a folder you already have on disk, or a git repo.';

  @override
  String get knowledgeNoResultsBody =>
      'Searches base names and document paths. Clear the search to see the whole tree.';

  @override
  String get knowledgePickDocument =>
      'Pick a document from the tree. These are your bases:';

  @override
  String get settingsSectionGeneral => 'General';

  @override
  String get settingsSectionJobsApi => 'Jobs API';

  @override
  String get settingsSectionChatGpt => 'ChatGPT';

  @override
  String get settingsSectionLocks => 'Locked';

  @override
  String get settingsBadgeNoWorker => 'no worker';

  @override
  String get settingsChatTextSizeHelp => 'Only the conversation threads.';

  @override
  String get settingsStatusLabel => 'Status';

  @override
  String get settingsTokenLabel => 'Token';

  @override
  String get settingsJobsApiRunning => 'running';

  @override
  String get settingsJobsApiStopped => 'stopped';

  @override
  String get settingsRegenerate => 'Regenerate';

  @override
  String settingsLockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count locked items',
      one: '1 locked item',
      zero: 'Nothing locked',
    );
    return '$_temp0';
  }

  @override
  String get settingsAboutCommunity => 'Discord community';

  @override
  String get settingsAboutWebsite => 'Website';

  @override
  String get settingsChatGptOff => 'off';

  @override
  String get settingsChatGptReady => 'ready';

  @override
  String get settingsChatGptReadyHelp =>
      'Copy the block and paste it into ChatGPT desktop\'s MCP settings.';

  @override
  String get settingsGptMcpMachine => 'Machine';

  @override
  String get settingsGptMcpConnection => 'ChatGPT connection';

  @override
  String get backupAgeNow => 'just now';

  @override
  String backupAgeMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String backupAgeHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String backupAgeDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String backupLastAt(String age) {
    return 'Last backup $age';
  }

  @override
  String get backupNoneYet => 'No backup yet';

  @override
  String backupRepoSize(String size) {
    return 'the repo takes $size';
  }

  @override
  String get backupWhereLocal => 'only on this machine';

  @override
  String get backupWhereUnpushed => 'not pushed to the remote';

  @override
  String get backupWhereRemote => 'pushed to the remote';

  @override
  String get backupAutoNote =>
      'Catalog changes are pushed on their own a little later; everything else when you press «Back up now». Each backup replaces the previous one.';

  @override
  String get backupNeedsAttention => 'check';

  @override
  String get backupUpToDate => 'up to date';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupFolderLabel => 'Vault folder';

  @override
  String get backupRepoLabel => 'Repo';

  @override
  String get backupRepoHint => 'git@github.com:user/keel-vault.git';

  @override
  String get backupChange => 'Change';

  @override
  String get backupUseThisFolder => 'Use this folder';

  @override
  String get backupWhatGoesInLabel => 'What goes in';

  @override
  String get backupWhatGoesIn =>
      'skills, rules, hooks, tools, workflows, MCPs, agents, projects, knowledge bases and settings';

  @override
  String get backupWhatNeverGoesLabel => 'What never goes';

  @override
  String get backupWhatNeverGoes =>
      'chat threads, sessions and secret values (only their names travel)';

  @override
  String get backupEmptyTitle => 'No vault folder yet';

  @override
  String get backupEmptyBody =>
      'Choose a folder for the vault —for example ~/keel-knowledge-bases, where your knowledge bases already live— or clone the repo of a vault you already have.';

  @override
  String get backupNotConfigured => 'no vault';

  @override
  String get backupChooseFolder => 'Choose folder…';

  @override
  String get backupRestoreTitle => 'Restore';

  @override
  String get backupRestoreHelp =>
      'From this machine\'s vault, from a cloned repo or from a file. Nothing is applied until you confirm.';

  @override
  String get backupRestoreFromVault => 'From the vault';

  @override
  String get backupRestoreFromRepo => 'Clone a repo…';

  @override
  String get backupRestoreFromFile => 'From a file…';

  @override
  String get backupFileTitle => 'Backup to a file';

  @override
  String get backupFileHelp =>
      'One portable file with what you choose, to carry to another machine of yours. It is the only path that carries secret VALUES, and only if you ask for them.';

  @override
  String get backupPreviewTitle => 'What it brings and what it overwrites';

  @override
  String backupSectionNothingOverwritten(int count) {
    return '$count · nothing overwritten';
  }

  @override
  String backupSectionOverwrites(int count, int overwritten, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      overwritten,
      locale: localeName,
      other: '$overwritten overwrite yours',
      one: '1 overwrites yours',
    );
    return '$count · $_temp0: $names';
  }

  @override
  String get backupOverwriteWarning =>
      'What is marked in red replaces what you have on this machine. A local secret that already has a value is never overwritten.';

  @override
  String get backupRestoreMarked => 'Restore what is marked';

  @override
  String get backupNotBrought => 'not brought';

  @override
  String get backupSectionTools => 'Tools';

  @override
  String get backupSectionRequirements => 'Requirements';

  @override
  String get backupSectionLayaForms => 'Laya forms';

  @override
  String get backupSectionLocks => 'Locks';

  @override
  String get backupExportIntro =>
      'One file with what you choose. References travel by name; working paths and sessions never travel.';

  @override
  String get backupExportWhat => 'What travels';

  @override
  String get backupExportSecretsHelp =>
      'The file carries them in plain text. Only to move them to another machine of yours: never share it.';

  @override
  String get backupImportIntro =>
      'Choose a backup file: before anything is applied you see what it brings and what it would overwrite.';

  @override
  String get backupFileLabel => 'File';

  @override
  String get backupNoFileChosen => 'None chosen';

  @override
  String get backupChooseFile => 'Choose file…';

  @override
  String backupFileKnowledgeDocsNote(String summary) {
    return 'Knowledge documents: $summary. They go with the Knowledge bases section.';
  }

  @override
  String backupFileSecretsLine(int count, int withValue) {
    return '$count · $withValue with a value · creates the missing ones and fills only the pending ones';
  }

  @override
  String backupVaultRestoreIntro(String fileName) {
    return 'Reads the $fileName in the vault folder. Nothing is applied until you confirm.';
  }

  @override
  String get backupVaultFileLabel => 'Vault backup';

  @override
  String backupVaultKnowledgeDocsNote(String summary) {
    return 'Knowledge documents in the zip: $summary. They go with the Knowledge bases section; bases that live inside the vault already came with the repo.';
  }

  @override
  String backupVaultSecretsNote(int count) {
    return 'The $count secrets the backup records are created WITHOUT a value: values never travel in the vault. They stay pending.';
  }

  @override
  String get backupCloneIntro =>
      'Brings the vault repo into an empty folder, adopts it as this machine\'s vault and shows you what the backup brings.';

  @override
  String get backupDestinationLabel => 'Destination folder';

  @override
  String get backupNoFolderChosen => 'None chosen';

  @override
  String get backupWelcomeTitle => 'This system is empty';

  @override
  String get backupWelcomeBody =>
      'If you had Keel on another machine, your vault brings everything back: skills, rules, tools, workflows, MCPs, agents, projects, knowledge bases and settings. Chat threads do not come back, and secrets come back by name, without their values.';

  @override
  String backupWelcomeAdoptNote(String fileName) {
    return 'If that folder already has the $fileName because you cloned the repo by hand, it is adopted as is and nothing is cloned.';
  }

  @override
  String get backupWelcomeBring => 'Bring everything and start';

  @override
  String get backupWelcomeSkip => 'Start from scratch';

  @override
  String get backupWelcomeEnter => 'Done, enter';

  @override
  String get remoteConnected => 'connected';

  @override
  String get remoteDisconnected => 'disconnected';

  @override
  String get remoteSessionEnded => 'session ended';

  @override
  String get remoteSignedOutTitle => 'Not connected to your Keel API';

  @override
  String get remoteSessionEndedTitle => 'Your session ended';

  @override
  String get remoteDeviceLabel => 'This machine';

  @override
  String get remoteNodeIdLabel => 'Node';

  @override
  String get remoteLastPollLabel => 'Last poll';

  @override
  String get remoteLastReportLabel => 'Last report';

  @override
  String get remoteTasksTakenLabel => 'Tasks taken';

  @override
  String get remoteKeelAiLabel => 'Keel AI';

  @override
  String get remoteKeelAiOn => 'active: chat with it from the Keel app';

  @override
  String get remoteKeelAiOff => 'not running on this PC';

  @override
  String get remoteProjectsLabel => 'Projects';

  @override
  String get pendingRequestWaitingLabel => 'WAITING ON YOU';

  @override
  String get pendingRequestSeeFull => 'View full';

  @override
  String sessionDecisionTitle(String handle, String title) {
    return '@$handle · $title';
  }

  @override
  String get sessionDecisionGrantOnce => 'Just this once';

  @override
  String get sessionDecisionGrantSession => 'This session';

  @override
  String get sessionDecisionGrantProfile => 'This agent here';

  @override
  String get sessionDecisionGrantApp => 'Always';

  @override
  String get sessionDecisionAnswerHint => 'Your answer';

  @override
  String get sessionDecisionAnswerSubmit => 'Reply';

  @override
  String get permissionGrantFullDisk => 'Grant full disk access';

  @override
  String get permissionExitPlanMode => 'Leave plan mode and continue';

  @override
  String permissionGrantTool(String tool) {
    return 'Allow $tool';
  }

  @override
  String get permissionCatalogTitle => 'Change to a locked item';

  @override
  String permissionCatalogItem(String kind, String name) {
    return 'Item: $kind · $name';
  }

  @override
  String permissionCatalogIntent(String intent) {
    return 'Intent: $intent';
  }

  @override
  String permissionCatalogReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String permissionCatalogRequestedBy(String requester) {
    return 'Requested by: $requester';
  }

  @override
  String get keelSectionTitle => 'Keel';

  @override
  String get keelSectionApprovals => 'Approvals';

  @override
  String get keelSectionHistory => 'History';

  @override
  String get keelSectionConnection => 'Connection';

  @override
  String get keelSectionThisMachine => 'This machine';

  @override
  String get keelSectionMachines => 'Machines';

  @override
  String get keelSectionRemoteSessions => 'Remote sessions';

  @override
  String get keelSectionTasks => 'Tasks';

  @override
  String get keelSectionServerChat => 'Server chat';

  @override
  String get keelSectionApprovalRules => 'Approval rules';

  @override
  String get keelSectionTickets => 'To do';

  @override
  String get keelTicketsEmpty => 'No tickets waiting.';

  @override
  String get keelTicketsNoProject => 'No project';

  @override
  String get keelTicketsLaunch => 'Launch';

  @override
  String get keelTicketsDestinationTitle => 'Where should it run?';

  @override
  String get keelTicketsSkip => 'Skip';

  @override
  String get keelTicketsSkipTitle => 'Skip this ticket?';

  @override
  String get keelTicketsNoDescription => 'No description.';

  @override
  String get keelTicketsNoteLabel => 'Note for Keel AI (optional)';

  @override
  String get keelTicketsNoteHint => 'Where to start, what to watch out for…';

  @override
  String get keelTicketsStatusDiscovered => 'To do';

  @override
  String get keelTicketsStatusQueued => 'In progress';

  @override
  String get keelTicketsStatusDone => 'Done';

  @override
  String get keelTicketsStatusSkipped => 'Skipped';

  @override
  String get keelSectionNodeActive => 'active node';

  @override
  String keelSectionPill(String state, String host) {
    return '$state · $host';
  }

  @override
  String get approvalsIntro =>
      'What your machines are waiting for you to decide. A decision here applies as it does from the web or the app, and leaves all three.';

  @override
  String get approvalsSignInForOthers =>
      'Sign in under «Connection» to also see your other machines\' approvals.';

  @override
  String get approvalsFilterPending => 'Pending';

  @override
  String get approvalsFilterPermissions => 'Permissions';

  @override
  String get approvalsFilterSteps => 'Steps';

  @override
  String get approvalsFilterGpt => 'GPT';

  @override
  String approvalsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending',
      one: '1 pending',
      zero: 'nothing pending',
    );
    return '$_temp0';
  }

  @override
  String get approvalsEmpty => 'Nothing is waiting for your decision.';

  @override
  String approvalsThisMachineGroup(String machine) {
    return 'This machine · $machine';
  }

  @override
  String get approvalsCategoryPermission => 'Permission';

  @override
  String get approvalsCategoryStep => 'Step approval';

  @override
  String get approvalsCategoryGpt => 'GPT';

  @override
  String get approvalsCategoryOther => 'Approval';

  @override
  String approvalsLocalHeadline(String kind, String project, String title) {
    return '$kind · #$project: $title';
  }

  @override
  String approvalsGptHeadline(String path) {
    return 'GPT asks for access to $path';
  }

  @override
  String approvalsMetaSession(String title) {
    return 'session «$title»';
  }

  @override
  String get approvalsOpenSession => 'Open the session';

  @override
  String get approvalsOtherMachineHint =>
      'another machine: approve or deny only';

  @override
  String get approvalsActionDeny => 'Deny';

  @override
  String get approvalsActionApprove => 'Approve';

  @override
  String get approvalsActionOnce => 'Approve once';

  @override
  String get approvalsActionSession => 'Always in this session';

  @override
  String get approvalsActionAgent => 'This agent here';

  @override
  String get approvalsActionAlways => 'Always';

  @override
  String get approvalsActionRead => 'Read only';

  @override
  String get approvalsActionReadWrite => 'Read and write';

  @override
  String get approvalsHistoryIntro =>
      'What was already decided on your machines: how it ended, who decided and when.';

  @override
  String get approvalsHistoryEmpty => 'Nothing decided yet.';

  @override
  String approvalsHistoryDecidedBy(String who) {
    return 'decided by $who';
  }

  @override
  String get approvalsHistoryOnMachine => 'answered on the machine';

  @override
  String get approvalStatusPending => 'pending';

  @override
  String get approvalStatusDeciding => 'applying';

  @override
  String get approvalStatusApproved => 'approved';

  @override
  String get approvalStatusDenied => 'denied';

  @override
  String get approvalStatusFailed => 'failed';

  @override
  String get approvalStatusResolvedElsewhere => 'resolved on the machine';

  @override
  String get approvalsToastView => 'View';

  @override
  String get approvalsToastDismiss => 'Close';

  @override
  String approvalsNotificationTitle(String kind, String project) {
    return 'Keel · $kind in #$project';
  }

  @override
  String approvalsNotificationTitleMachine(String kind, String machine) {
    return 'Keel · $kind on $machine';
  }

  @override
  String get dockToolKeel => 'Keel approvals';

  @override
  String get approvalRulesIntro =>
      'This machine\'s sessions with «Accept all» turned on from the Keel app: their permissions are approved on their own while they stay open.';

  @override
  String get approvalRulesEmpty =>
      'No session on this machine has «Accept all» turned on.';

  @override
  String get approvalRulesNodeOff =>
      '«Accept all» lives on the node, and this machine is not connected as a node. Connect it under «This machine».';

  @override
  String get threadChangesTitle => 'Changes in this step';

  @override
  String threadChangesFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String threadDiffFolded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unchanged lines',
      one: '1 unchanged line',
    );
    return '… $_temp0 · show';
  }

  @override
  String get threadImpactTitle => 'Where it lands';

  @override
  String get threadImpactSubtitle =>
      'from the changed file to what uses it and to the tests';

  @override
  String get threadImpactSource => 'from the step\'s searches and tests';

  @override
  String threadImpactChanged(String detail) {
    return 'changed · $detail';
  }

  @override
  String get threadImpactChangedPlain => 'changed';

  @override
  String threadImpactTestDetail(String label, String detail) {
    return '$label · $detail';
  }

  @override
  String get threadImpactLegendChanged => 'changed / passes';

  @override
  String get threadImpactLegendFails => 'fails';

  @override
  String get threadImpactLegendUses => 'uses it, unchanged';

  @override
  String get threadImpactLegendFailPath =>
      '— — the red line is where the failure comes in';

  @override
  String get threadCoverageTitle => 'Change coverage';

  @override
  String threadCoverageResolved(int resolved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total areas resolved',
      one: '1 area resolved',
    );
    return '$resolved of $_temp0';
  }

  @override
  String threadCoverageNotApplicable(int count) {
    return '$count not applicable';
  }

  @override
  String get threadCoverageAreaModel => 'Model';

  @override
  String get threadCoverageAreaSerialization => 'Serialization';

  @override
  String get threadCoverageAreaPersistence => 'Persistence';

  @override
  String get threadCoverageAreaDataMigration => 'Data migration';

  @override
  String get threadCoverageAreaCallers => 'Callers';

  @override
  String get threadCoverageAreaCompatibility => 'Compatibility';

  @override
  String get threadCoverageAreaTests => 'Tests';

  @override
  String get threadCoverageAreaUi => 'UI';

  @override
  String get threadCoverageStatusSatisfied => '✓ resolved';

  @override
  String get threadCoverageStatusPending => '○ pending';

  @override
  String get threadCoverageStatusNotApplicable => '— not applicable';

  @override
  String get threadUsageTitle => 'Session usage';

  @override
  String get threadUsageSubtitle => 'context and time per agent';

  @override
  String threadUsageShareTime(int percent, String duration) {
    return '$percent % · $duration';
  }

  @override
  String threadUsageSubagents(String label) {
    return '↳ $label';
  }

  @override
  String threadDurationSeconds(int count) {
    return '$count s';
  }

  @override
  String threadDurationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String threadTokensCount(int count) {
    return '$count tok';
  }

  @override
  String threadTokensThousands(int count) {
    return '$count k tok';
  }

  @override
  String threadTokensMillions(String count) {
    return '$count M tok';
  }

  @override
  String threadVerdictByline(String author, String time) {
    return ' · $author · $time';
  }

  @override
  String threadVerdictCheckOk(String label) {
    return '✓ $label';
  }

  @override
  String threadVerdictCheckFailed(String label) {
    return '✗ $label';
  }

  @override
  String threadVerdictCheckPending(String label) {
    return '○ $label';
  }

  @override
  String get threadVerdictNext => 'Continue';

  @override
  String get threadVerdictEvidence => 'See evidence';

  @override
  String mermaidRenderFailed(String error) {
    return 'Could not draw the diagram ($error)';
  }

  @override
  String get reportFenceAgent => 'Agent';

  @override
  String get reportFenceDone => 'Work completed';

  @override
  String get reportFenceStation => 'Project';

  @override
  String get reportFencePlan => 'Plan';

  @override
  String get reportFenceProject => 'Project';

  @override
  String get reportFenceRule => 'Rule';

  @override
  String get reportFenceSkill => 'Skill';

  @override
  String get reportFenceWorkflow => 'Workflow';

  @override
  String get reportFieldEmpty => 'Not set';

  @override
  String get reportFieldAgents => 'Agents';

  @override
  String get reportFieldCapabilities => 'Capabilities';

  @override
  String get reportFieldFolder => 'Working directory';

  @override
  String get reportFieldKnowledge => 'Knowledge';

  @override
  String get reportFieldContent => 'Content';

  @override
  String get reportFieldWhen => 'When it applies';

  @override
  String get reportFieldGates => 'Quality gates';

  @override
  String get reportFieldGlobal => 'Global';

  @override
  String get reportFieldHandle => 'Handle';

  @override
  String get reportFieldInstructions => 'Instructions';

  @override
  String get reportFieldMcps => 'MCPs';

  @override
  String get reportFieldName => 'Name';

  @override
  String get reportFieldPurpose => 'Purpose';

  @override
  String get reportFieldPoints => 'Points';

  @override
  String get reportFieldRules => 'Rules';

  @override
  String get reportFieldOwner => 'Owner';

  @override
  String get reportFieldRole => 'Role';

  @override
  String get reportFieldSkills => 'Skills';

  @override
  String get reportFieldType => 'Type';

  @override
  String get reportFieldTools => 'Tools';

  @override
  String get reportFieldWorkflows => 'Workflows';

  @override
  String get reportFieldHooks => 'Hooks';

  @override
  String get reportFieldMaintained => 'Maintained';

  @override
  String get reportFieldProvider => 'Provider';

  @override
  String get reportFieldModel => 'Model';

  @override
  String get reportFieldEffort => 'Effort';

  @override
  String get reportFieldBuilder => 'Builder';

  @override
  String get reportFieldBuildsRoadmap => 'Builds roadmap';

  @override
  String get threadTabThread => 'Thread';

  @override
  String get threadTabChanges => 'Changes';

  @override
  String get threadTabTools => 'Tools';

  @override
  String get threadTabUsage => 'Usage';

  @override
  String threadTabCount(String label, int count) {
    return '$label · $count';
  }

  @override
  String threadHeaderWorkflow(String name) {
    return 'workflow $name';
  }

  @override
  String threadHeaderStep(int current, int total) {
    return 'step $current of $total';
  }

  @override
  String threadContextTooltip(String used, String total) {
    return 'Context: $used of $total tokens';
  }

  @override
  String get threadCrewOwner => 'owner';

  @override
  String threadCrewFilter(String name) {
    return 'Show only $name';
  }

  @override
  String threadStepDone(String duration) {
    return '✓ $duration';
  }

  @override
  String threadStepRunning(String duration) {
    return '● running · $duration';
  }

  @override
  String get threadStepPending => 'pending';

  @override
  String threadStepFailed(String duration) {
    return '✗ failed · $duration';
  }

  @override
  String threadToolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tools',
      one: '1 tool',
    );
    return '$_temp0';
  }

  @override
  String threadSubagentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subagents',
      one: '1 subagent',
    );
    return '$_temp0';
  }

  @override
  String threadToolsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more tools',
      one: '+1 more tool',
    );
    return '$_temp0';
  }

  @override
  String threadToolsShowAll(int count) {
    return 'show all $count';
  }

  @override
  String get threadToolsFold => 'collapse';

  @override
  String get threadToolTagMcp => 'MCP';

  @override
  String get threadToolTagSkill => 'skill';

  @override
  String get threadToolRunning => '…';

  @override
  String threadToolOk(String summary) {
    return '✓ $summary';
  }

  @override
  String get threadToolOkPlain => '✓';

  @override
  String threadToolError(String summary) {
    return '✗ $summary';
  }

  @override
  String get threadToolErrorPlain => '✗';

  @override
  String threadToolMillis(int count) {
    return '$count ms';
  }

  @override
  String threadToolSeconds(String value) {
    return '$value s';
  }

  @override
  String get threadToolCategoryInternal => 'Built-in';

  @override
  String get threadToolCategorySkill => 'Skills';

  @override
  String get threadToolCategoryMcp => 'MCP';

  @override
  String get threadToolCategoryKeel => 'Keel';

  @override
  String get threadToolPanelName => 'Tool';

  @override
  String get threadToolPanelTarget => 'Target';

  @override
  String get threadToolPanelResult => 'Result';

  @override
  String get threadToolPanelNoResult => 'No result reported.';

  @override
  String get threadToolPanelStatus => 'Status';

  @override
  String get threadToolPanelDuration => 'Duration';

  @override
  String get threadToolPanelStarted => 'Started';

  @override
  String get threadToolStatusRunning => 'running';

  @override
  String get threadToolStatusOk => 'succeeded';

  @override
  String get threadToolStatusError => 'failed';

  @override
  String threadSubagentTitle(String type) {
    return 'Subagent $type';
  }

  @override
  String get threadSubagentParallel => 'in parallel';

  @override
  String threadSubagentAsk(String ask) {
    return '“$ask”';
  }

  @override
  String threadSubagentShowTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '▸ show its $count tools',
      one: '▸ show its tool',
    );
    return '$_temp0';
  }

  @override
  String get threadSubagentShowAll => '▸ show all';

  @override
  String get threadSubagentFold => '▾ collapse';

  @override
  String get threadMessageChangesTitle => 'Changes in this message';

  @override
  String get threadSessionChangesTitle => 'Session changes';

  @override
  String get threadChangesEmpty =>
      'This session has not changed any files yet.';

  @override
  String get threadToolsEmpty => 'No tools used yet.';

  @override
  String get threadUsageEmpty => 'No usage measured yet.';

  @override
  String threadVerdictNextTo(String step) {
    return 'Continue: $step';
  }

  @override
  String get automodeNewWatcher => 'New watcher';

  @override
  String markdownTableRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return '$_temp0';
  }

  @override
  String get verificationTitle => 'Verification';

  @override
  String verificationSummaryOk(int count) {
    return '$count done';
  }

  @override
  String verificationSummaryFailed(int count) {
    return '$count failed';
  }

  @override
  String verificationSummaryPending(int count) {
    return '$count pending';
  }

  @override
  String verificationSummaryNotDone(int count) {
    return '$count not done';
  }

  @override
  String get verificationPillOk => 'passes';

  @override
  String get verificationPillFailed => 'fails';

  @override
  String get verificationPillPending => 'pending';

  @override
  String get verificationPillNotDone => 'not done';

  @override
  String get counterfactualsTitle => 'Counterfactuals';

  @override
  String counterfactualsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes',
      one: '1 change',
    );
    return '$_temp0';
  }

  @override
  String get counterfactualsAllRestored => 'all restored';

  @override
  String counterfactualsNotRestored(int count) {
    return '$count not restored';
  }

  @override
  String get counterfactualBreaks => 'breaks';

  @override
  String get counterfactualWhy => 'why';

  @override
  String get counterfactualUncaught => 'no test catches it';

  @override
  String get testRunRunningTitle => 'Running tests';

  @override
  String testRunPassedCount(int count) {
    return '$count passing';
  }

  @override
  String testRunFailedCount(int count) {
    return '$count failing';
  }

  @override
  String testRunRunningCount(int count) {
    return '$count running';
  }

  @override
  String testRunQueuedCount(int count) {
    return '$count queued';
  }

  @override
  String testRunSkippedCount(int count) {
    return '$count skipped';
  }

  @override
  String testRunFailedOfTotal(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'failing',
      one: 'failing',
    );
    return '$_temp0 of $total';
  }

  @override
  String testRunPassedWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'passing',
      one: 'passing',
    );
    return '$_temp0';
  }

  @override
  String get testRunFilterAll => 'All';

  @override
  String testRunFilterFailed(int count) {
    return 'Failing $count';
  }

  @override
  String testRunFilterPassed(int count) {
    return 'Passing $count';
  }

  @override
  String testRunMoreFiles(int count) {
    return '+ $count more files · failing ones open on their own';
  }

  @override
  String testRunMoreTests(int count) {
    return '+ $count more tests';
  }

  @override
  String get testRunTestRunning => 'running';

  @override
  String get testRunCopyFailure => 'Copy the failure';

  @override
  String get testRunCopied => 'Copied';

  @override
  String get testRunEmpty => 'Waiting for the first tests…';

  @override
  String get testRunFilterEmpty => 'No tests match this filter';

  @override
  String testRunDurationMs(int count) {
    return '$count ms';
  }

  @override
  String testRunDurationSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String testRunFileProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String threadImpactMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more files',
      one: '+1 more file',
    );
    return '$_temp0';
  }

  @override
  String get threadImpactUsesReads => 'reads it · unchanged';

  @override
  String get threadAskLine => 'ask';

  @override
  String threadAskLineNumber(int number) {
    return 'line $number';
  }

  @override
  String get threadAskLineSend => 'Ask';

  @override
  String planTaskVersion(int version) {
    return ' · v$version';
  }

  @override
  String get planStatusDone => 'done';

  @override
  String get planStatusRunning => 'running';

  @override
  String get planStatusPending => 'pending';

  @override
  String get planStatusFailed => 'failed';

  @override
  String get planStatusDiscarded => 'discarded';

  @override
  String get planDetailTicket => 'Ticket';

  @override
  String get planDetailOwner => 'Owner';

  @override
  String get planDetailStep => 'Flow step';

  @override
  String get planDetailStarted => 'Started';

  @override
  String get planDetailUses => 'Uses';

  @override
  String get planDetailLastSaid => 'Last thing it said';

  @override
  String planDetailStepOf(int current, int total) {
    return '$current of $total';
  }

  @override
  String get planTicketOpenLinear => 'open in Linear ↗';

  @override
  String get planTicketOpenGithub => 'open in GitHub ↗';

  @override
  String get planClosedComplete => 'plan complete';

  @override
  String planClosedDiscarded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'plan closed · $count discarded',
      one: 'plan closed · 1 discarded',
    );
    return '$_temp0';
  }

  @override
  String get planActionMenu => '⋯ discard';

  @override
  String get planActionDiscard => 'Discard this task';

  @override
  String get planActionComplete => '✓ Mark as complete';

  @override
  String get planActionGoToStep => 'Go to the step in the thread';

  @override
  String testRunRowRunning(String clock) {
    return '● running · $clock';
  }

  @override
  String testRunRowFailed(int count, String clock) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failing',
      one: '1 failing',
    );
    return '✗ $_temp0 · $clock';
  }

  @override
  String testRunRowPassed(int count, String clock) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pass',
      one: '1 passes',
    );
    return '✓ $_temp0 · $clock';
  }

  @override
  String referencePeekLine(int line) {
    return 'line $line';
  }

  @override
  String referencePeekLines(int from, int to) {
    return 'lines $from–$to';
  }

  @override
  String referencePeekRepo(String name) {
    return 'in the #$name repo';
  }

  @override
  String get referencePeekAsItIsNow => 'as it is now';

  @override
  String referencePeekSessionChange(String change) {
    return 'this session\'s change on this line: $change';
  }

  @override
  String referencePeekMessageChange(String change) {
    return 'this message\'s change on this line: $change';
  }

  @override
  String get referencePeekChangeNone => 'none';

  @override
  String get referencePeekChangeAdded => 'added it';

  @override
  String get referencePeekChangeChanged => 'changed it';

  @override
  String get referencePeekCopy => '⧉ copy';

  @override
  String get referencePeekCopied => '✓ copied';

  @override
  String get referencePeekWholeFile => 'whole file';

  @override
  String get referencePeekClose => 'Close';

  @override
  String referencePeekLinesBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines before',
      one: '1 line before',
    );
    return '$_temp0 · show';
  }

  @override
  String referencePeekLinesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines after',
      one: '1 line after',
    );
    return '$_temp0 · show';
  }

  @override
  String referencePeekMatches(int count) {
    return '$count matches · pick one';
  }

  @override
  String referencePeekEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String closingReadyTitle(String title) {
    return '$title · ready for review';
  }

  @override
  String closingNoGoTitle(String title) {
    return '$title · NO-GO · not delivered';
  }

  @override
  String closingBlockedTitle(String title) {
    return '$title · blocked · not delivered';
  }

  @override
  String closingAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
    );
    return '$_temp0';
  }

  @override
  String closingPullRequest(int number) {
    return 'PR #$number';
  }

  @override
  String get closingNoPullRequest => 'no PR';

  @override
  String closingStoppedAt(String step) {
    return 'stopped at «$step»';
  }

  @override
  String get closingConfidence => 'confidence';

  @override
  String get closingOpenPr => 'Open PR';

  @override
  String get closingMerged => 'Merged';

  @override
  String get closingCleanupTitle => 'WORKTREE CLEANUP';

  @override
  String get closingCleanupRemoveWorktree => 'Remove the session\'s worktree';

  @override
  String get closingCleanupPullMain => 'Pull main in the main tree';

  @override
  String get closingCleanupDeleteBranch => 'Delete the merged local branch';

  @override
  String get closingCleanupNoWorktree => 'no worktree has this branch';

  @override
  String get closingCleanupActiveWorktree =>
      'it is the folder the project works in';

  @override
  String get closingCleanupUncommitted => 'skipped: it has uncommitted changes';

  @override
  String get closingCleanupUnpushed =>
      'skipped: it has commits that are not on the remote';

  @override
  String get closingCleanupBranchInUse =>
      'skipped: a worktree still has it checked out';

  @override
  String get closingCleanupNoBranch => 'the branch no longer exists locally';

  @override
  String get closingCleanupNotMerged => 'skipped: git does not see it merged';

  @override
  String get closingCleanupNotOnBase => 'skipped: the main tree is not on main';

  @override
  String get closingCleanupMainDirty =>
      'skipped: the main tree has uncommitted changes';

  @override
  String get closingCleanupNoRemote => 'skipped: the repo has no origin';

  @override
  String get closingCleanupGitError => 'git failed';

  @override
  String get closingRetry => 'Implement again';

  @override
  String get closingCopySummary => '⧉ copy summary';

  @override
  String get closingCopied => '✓ copied';

  @override
  String get closingDoneTitle => 'WHAT WAS DONE AND WHY';

  @override
  String get closingKeptTitle => 'WHAT DID LAND';

  @override
  String get closingNotDoneTitle => 'WHAT WASN\'T AND WHY';

  @override
  String get closingNotDoneBlockedTitle => 'WHAT WASN\'T DONE AND WHY';

  @override
  String get closingBlockersTitle => 'WHAT STOPPED IT';

  @override
  String get closingTestsTitle => 'TESTS';

  @override
  String get closingConfidenceTitle => 'CONFIDENCE · HOW IT\'S COMPUTED';

  @override
  String get closingConfidenceNote =>
      'Every factor that applies weighs the same; what wasn\'t tested lowers the confidence instead of being ignored.';

  @override
  String get closingTouchedTitle => 'WHERE IT TOUCHED';

  @override
  String get closingTouchedBrokeTitle =>
      'WHERE IT TOUCHED · AND WHERE IT BROKE';

  @override
  String get closingContextTitle => 'WHAT WAS TAKEN INTO ACCOUNT';

  @override
  String get closingFactorTests => 'Tests of the change';

  @override
  String get closingFactorCoverage => 'Area coverage';

  @override
  String get closingFactorAudit => 'Audit';

  @override
  String get closingFactorMutations => 'Mutations';

  @override
  String get closingFactorDevice => 'On device';

  @override
  String get closingDelivery => 'Delivery (PR)';

  @override
  String get closingDeliveryNoGo => 'the audit said NO-GO; no PR is opened';

  @override
  String get closingDeliveryBlocked => 'the case got blocked; no PR is opened';

  @override
  String closingFailedTests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tests fail',
      one: '1 test fails',
    );
    return '$_temp0';
  }

  @override
  String closingTodo(String todo) {
    return '→ what to do: $todo';
  }

  @override
  String closingKpiFailing(int total) {
    return 'failing of $total';
  }

  @override
  String get closingKpiPassing => 'all pass';

  @override
  String get closingKpiMutations => 'mutations caught';

  @override
  String closingTestedBehaviours(String list) {
    return 'What they test: $list.';
  }

  @override
  String closingTouchProduction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count production files',
      one: '1 production file',
    );
    return '$_temp0';
  }

  @override
  String closingTouchTests(int count) {
    return '$count test';
  }

  @override
  String closingTouchOutOfScope(String files) {
    return 'outside the ticket: $files';
  }

  @override
  String get closingFailPathLegend =>
      'the red line is where the failure comes in';

  @override
  String get closingContextAgents => 'Agents';

  @override
  String get closingContextSkills => 'Skills';

  @override
  String get closingContextRules => 'Rules';

  @override
  String get closingContextDocuments => 'Documentation';

  @override
  String get closingContextTools => 'Tools';

  @override
  String closingSubagents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subagents',
      one: '1 subagent',
    );
    return '$_temp0';
  }

  @override
  String closingKnowledgeBase(String name) {
    return 'knowledge base: $name';
  }

  @override
  String get closingToolMcp => 'MCP';

  @override
  String get closingToolKeel => 'Keel';

  @override
  String threadCrewAll(int count) {
    return 'Team · $count';
  }

  @override
  String get threadCrewPanelHint =>
      'Pick an agent to see only their part of the thread.';

  @override
  String get diagramDefaultTitle => 'Diagram';

  @override
  String get diagramExpand => '⤢ expand';

  @override
  String get diagramExpandTooltip => 'Open the full diagram, with zoom';

  @override
  String get diagramShowAll => '⤢ see all';

  @override
  String get diagramSavePng => '↓ PNG';

  @override
  String get diagramCopy => '⧉ copy';

  @override
  String get diagramCopied => '✓ copied';

  @override
  String get diagramCopyTooltip => 'Copy the mermaid source';

  @override
  String get diagramFileName => 'diagram.png';

  @override
  String get diagramPanelHint =>
      'drag or scroll to move · pinch or use the wheel to zoom';

  @override
  String githubRefPull(int number) {
    return 'PR #$number';
  }

  @override
  String githubRefIssue(int number) {
    return 'Issue #$number';
  }

  @override
  String get planNoticeTitle => 'Work plan';

  @override
  String planNoticeProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get agentQuestionAsks => 'asks you';

  @override
  String get agentQuestionWaiting => 'the step is waiting for your answer';

  @override
  String get agentQuestionAnswerHint => 'or type your answer…';

  @override
  String get prLivePhaseDraft => 'Draft';

  @override
  String get prLivePhaseOpen => 'Open';

  @override
  String get prLivePhaseMerged => 'Merged';

  @override
  String get prLivePhaseClosed => 'Closed';

  @override
  String get prLiveReviewApproved => 'Approved';

  @override
  String get prLiveReviewChangesRequested => 'Changes requested';

  @override
  String get prLiveReviewRequired => 'Review required';

  @override
  String get prLiveConflicts => 'Conflicts';

  @override
  String prLiveChecksPassed(int count) {
    return '$count ✓';
  }

  @override
  String prLiveChecksPending(int count) {
    return '$count in progress';
  }

  @override
  String prLiveChecksFailed(int count) {
    return '$count ✗';
  }

  @override
  String prLiveChecksSkipped(int count) {
    return '$count skipped';
  }

  @override
  String get prLiveNoChecks => 'No checks';

  @override
  String get prLiveLoading => 'Reading the status…';

  @override
  String get prLiveUnavailable => 'Could not read the PR status';

  @override
  String get prLiveCheckQueued => 'Queued';

  @override
  String get prLiveCheckRunning => 'In progress';

  @override
  String get prLiveCheckPassed => 'Passed';

  @override
  String get prLiveCheckFailed => 'Failed';

  @override
  String get prLiveCheckSkipped => 'Skipped';

  @override
  String prReviewNotice(int number, int count) {
    return 'PR #$number: $count new review comments, the session is attending them';
  }

  @override
  String get prReviewNoticeDismiss => 'Dismiss notice';

  @override
  String prReviewSessionPrompt(
    int count,
    int number,
    String url,
    String comments,
  ) {
    return 'There are $count new review comments on PR #$number ($url). Attend them following the `github-pr-feedback` skill exactly as it says: investigate each comment against the real code, fix what applies, reply in each thread and push, keeping the skill\'s own preview and approval rules.\n\n$comments';
  }

  @override
  String get labelRea => 'Rea';

  @override
  String get reaTitle => 'Rea · implementation fidelity';

  @override
  String get reaIntro =>
      'Keel proves that an implementation is faithful to what was proposed — a mockup, a business rule or, in a migration, the origin app — with evidence, not opinions. The keel-rea tools capture and compare screens, run verifiers and keep the obligation ledger in TASKS/.rea of each project.';

  @override
  String get reaStatusTitle => 'Status';

  @override
  String get reaServerLabel => 'Server';

  @override
  String get reaServerRunning => 'keel-rea is running';

  @override
  String get reaServerIdle =>
      'Starts with the first step that declares keel-rea';

  @override
  String get reaWorkflowLabel => 'Workflow';

  @override
  String get reaWorkflowSeeded => 'rea is registered; edit it in Processes';

  @override
  String get reaWorkflowMissing => 'The rea workflow is not registered';

  @override
  String get reaToolsLabel => 'Tools';

  @override
  String reaToolCounts(int available, int pending) {
    return '$available compiled, $pending pending';
  }

  @override
  String get reaUsageLabel => 'How to use';

  @override
  String get reaUsage =>
      'Assign the rea workflow to a project and open a session with it. The first step captures or imports the source and writes the obligations; the second derives tasks in TASKS/ with their screenshots; after implementing, the last steps compare and verify. It only closes with coverage ready.';

  @override
  String get reaFlowTitle => 'Flow';

  @override
  String get reaFlowNoDependency => 'Starts the case';

  @override
  String reaFlowDependsOn(String nodes) {
    return 'After: $nodes';
  }

  @override
  String reaToolsTitle(int count) {
    return 'Compiled tools · $count';
  }

  @override
  String reaPendingTitle(int count) {
    return 'Pending · $count';
  }

  @override
  String get reaToolAvailable => 'available';

  @override
  String get reaToolPending => 'pending';

  @override
  String get reaToolUsageLabel => 'Usage';

  @override
  String get reaToolDependencyLabel => 'Depends on';

  @override
  String get reaToolTaskLabel => 'Task';

  @override
  String get engineChainTitle => 'Fallback engines';

  @override
  String get engineChainStepTitle => 'Step engines';

  @override
  String get engineChainHelp =>
      'If the provider of the engine before fails (credits, limits, authentication, outage or missing CLI), the same turn runs again on the next one, in this order. A work failure never switches engines.';

  @override
  String get engineChainEmpty => 'No fallback engines.';

  @override
  String get engineChainStepEmpty =>
      'No engines of its own: the step uses the member\'s.';

  @override
  String get engineChainAdd => 'Add engine';

  @override
  String get engineChainPrimary => 'Primary';

  @override
  String engineChainFallback(int number) {
    return 'Fallback $number';
  }

  @override
  String get engineChainMoveUp => 'Move up';

  @override
  String get engineChainMoveDown => 'Move down';

  @override
  String get engineChainRemove => 'Remove';

  @override
  String get engineChainProviderLabel => 'Provider';

  @override
  String get engineChainEffortLabel => 'Effort';

  @override
  String get engineChainNone => 'none';

  @override
  String get memberEngineInheritFallbacks => 'Use the agent\'s fallbacks';

  @override
  String memberEngineAgentFallbacks(Object engines) {
    return 'The agent\'s: $engines';
  }

  @override
  String get dockFlowStepEngines => 'Engines for this step';

  @override
  String dockFlowFallbacks(Object engines) {
    return 'fallback: $engines';
  }

  @override
  String stepEnginesTitle(Object step) {
    return 'Engines for \"$step\"';
  }

  @override
  String stepEnginesScope(Object project) {
    return 'Only for this step in #$project: it wins over the member\'s engine and the agent\'s.';
  }

  @override
  String get stepEnginesInherit => 'Use the member\'s engines';

  @override
  String stepEnginesMemberChain(Object engines) {
    return 'The member runs on: $engines';
  }

  @override
  String get usageLocalContext => 'Context';

  @override
  String get usageLocalClear => 'Clear';

  @override
  String get usageLocalClearTooltip =>
      'Unloads the model from Ollama: its context and memory are freed. A chat keeps its own history.';

  @override
  String get ruleActivationTitle => 'When it applies';

  @override
  String get ruleActivationAlways => 'Always';

  @override
  String get ruleActivationOnDemand => 'On demand';

  @override
  String get ruleActivationByFiles => 'By files';

  @override
  String get ruleActivationAlwaysHelp =>
      'Travels whole on every turn. For prohibitions and whatever must always hold.';

  @override
  String get ruleActivationOnDemandHelp =>
      'The agent sees one line and reads the rule when its area comes up. For long guides.';

  @override
  String get ruleActivationByFilesHelp =>
      'Keel does not let the agent change those files with its edit tools until it has read the rule.';

  @override
  String get ruleDescriptionLabel => 'What it is for, in one line';

  @override
  String get ruleFilesLabel => 'Files';

  @override
  String get ruleFilesHelp => 'Separated by commas: lib/**.dart, *.sql';

  @override
  String get stepContextTitle => 'Context of this step';

  @override
  String get stepContextInherited => 'Uses the skills and tools of its agent';

  @override
  String get stepContextHelp =>
      'Skills and tools replace the agent\'s in this step. Rules are added to the agent\'s and the project\'s.';

  @override
  String stepContextSummary(int skills, int rules, int tools) {
    String _temp0 = intl.Intl.pluralLogic(
      skills,
      locale: localeName,
      other: '$skills skills',
      one: '1 skill',
    );
    String _temp1 = intl.Intl.pluralLogic(
      rules,
      locale: localeName,
      other: '$rules rules',
      one: '1 rule',
    );
    String _temp2 = intl.Intl.pluralLogic(
      tools,
      locale: localeName,
      other: '$tools tools',
      one: '1 tool',
    );
    return '$_temp0 · $_temp1 · $_temp2';
  }

  @override
  String get sidebarMenuMemory => 'Memory';

  @override
  String memoryTitle(String project) {
    return 'Memory of $project';
  }

  @override
  String get memorySearchHint => 'Search the memory';

  @override
  String get memoryNewTitle => 'New memory';

  @override
  String get memoryEditTitle => 'Edit memory';

  @override
  String get memoryDescriptionLabel => 'What it says, in one line';

  @override
  String get memoryDescriptionHelp =>
      'The only part every conversation sees. The text is read when it is needed.';

  @override
  String get memoryContentLabel => 'Text';

  @override
  String get memoryKindDecision => 'Decision';

  @override
  String get memoryKindPreference => 'Preference';

  @override
  String get memoryKindReference => 'Reference';

  @override
  String get memoryKindFact => 'Fact';

  @override
  String get memoryForgetTitle => 'Forget this memory?';

  @override
  String memoryForgetBody(String name) {
    return '\"$name\" is deleted and the agents of the project stop seeing it. It cannot be undone.';
  }

  @override
  String get memoryAuthorPerson => 'you';

  @override
  String memoryWrittenBy(String author, String date) {
    return 'Written by $author on $date';
  }

  @override
  String get memoryEmptyTitle => 'Nothing remembered yet';

  @override
  String get memoryEmptyBody =>
      'The agents save here what will matter in another conversation: decisions, how you like the work done, where things are. You can add your own.';

  @override
  String get toolSuggestionsTitle => 'Repeated work';

  @override
  String get toolSuggestionsIntro =>
      'Keel looked at the commands your agents ran, on this machine and without a model. Each one below could be a tool. Nothing is created until you register it.';

  @override
  String get toolSuggestionsEmptyTitle => 'Nothing repeats enough yet';

  @override
  String get toolSuggestionsEmptyBody =>
      'A suggestion appears when at least 5 sessions did the same work by hand.';

  @override
  String toolSuggestionMeta(int calls, int sessions) {
    final intl.NumberFormat callsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String callsString = callsNumberFormat.format(calls);
    final intl.NumberFormat sessionsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String sessionsString = sessionsNumberFormat.format(sessions);

    return '$callsString times in $sessionsString sessions';
  }

  @override
  String get toolSuggestionReads => 'only reads';

  @override
  String get toolSuggestionWrites => 'makes changes';

  @override
  String toolSuggestionCovered(String tool) {
    return '$tool does it';
  }

  @override
  String get toolSuggestionCreate => 'Create tool';

  @override
  String get toolSuggestionStepsLabel => 'Steps';

  @override
  String get toolSuggestionCostLabel => 'Typed by hand';

  @override
  String toolSuggestionCost(int tokens, int projects) {
    final intl.NumberFormat tokensNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String tokensString = tokensNumberFormat.format(tokens);
    final intl.NumberFormat projectsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String projectsString = projectsNumberFormat.format(projects);

    return 'About $tokensString tokens so far. Projects: $projectsString';
  }

  @override
  String get toolSuggestionResultLabel => 'Result';

  @override
  String toolSuggestionTry(String project) {
    return 'Try in $project';
  }

  @override
  String get toolSuggestionNoTrial =>
      'It makes changes, so Keel does not try it. Review the script before you register it.';
}
