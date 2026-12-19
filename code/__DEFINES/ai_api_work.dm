/// Most jobs one owner (a cyborg, a brain) may have queued or running in the AI API work subsystem.
#define AI_API_WORK_MAX_PER_OWNER 2
/// Most jobs queued or running in the AI API work subsystem at once.
#define AI_API_WORK_MAX_QUEUE 20
/// Units of work (turfs or atoms) a job does in one run_step() call by default.
#define AI_API_WORK_STEP_BUDGET 200
/// Most run_step() calls a test helper makes before it gives up on a job.
#define AI_API_WORK_TEST_MAX_STEPS 5000
