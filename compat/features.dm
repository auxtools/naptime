#if DM_VERSION >= 516
#define HAS_PAIR_LOOPS
#endif

#if DM_VERSION > 516 || (DM_VERSION == 516 && DM_BUILD >= 1673)
#define HAS_POINTER_UPDATES
#define HAS_SAFE_NEW
#endif

#if DM_VERSION != 516 || DM_BUILD < 1668 || DM_BUILD >= 1673
#define HAS_CALL_DEREF
#endif

#define POINTER_SKIP "compiler rejects pointer updates before 516.1673"
#define CHAIN_SKIP "516.1691 compiler hang"

#if DM_VERSION != 516 || DM_BUILD != 1691
#define SAFE_CHAINS
#ifdef HAS_POINTER_UPDATES
#define HAS_SAFE_UPDATES
#endif
#define UPDATE_SKIP POINTER_SKIP
#else
#define UPDATE_SKIP CHAIN_SKIP
#endif

#if DM_VERSION != 516 || DM_BUILD != 1690
#define HAS_FOR_LABELS
#define SAFE_PREFIX_REFERENCE
#endif

#if DM_VERSION > 516 || (DM_VERSION == 516 && DM_BUILD >= 1690)
#define SAFE_NESTED_ITERATION
#define HAS_ICON_SIZE
#define HAS_POWER_PRAGMA
#define SAFE_INNER_LABELS
#endif

#if DM_VERSION > 516 || (DM_VERSION == 516 && DM_BUILD >= 1691)
#define SAFE_APPEARANCE_COPY
#endif
