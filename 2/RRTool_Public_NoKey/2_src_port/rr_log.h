/* rr_log.h - logging profile switch.

   Defined only when the build is compiled with /DRR_DELIVERY=1, through
   build_delivery.bat. The delivery profile compiles the three verbose writers
   out of the binary entirely, so their log file names disappear too:

     rr_exp.c   elog()     -> rr_exp.log        (worker thread)
     rr_game.c  dlog()     -> discovery.log     (discovery worker)
     rr_esp.c   hklogf()   -> hotkeys.log       (input paths, every hotkey)

   All three are file-scope static, so the macro can simply replace the
   definition; every call site becomes (void)0 with no function call. status.log,
   wv2_error.log and robrun_runtime.txt are deliberately left untouched: the
   launcher reads status.log, the menu writes wv2_error.log on failure, and the
   runtime cache is a feature, not a trace.

   The debug profile is the default: no RR_DELIVERY, everything logs. */
#ifndef RR_LOG_H
#define RR_LOG_H

#if defined(RR_DELIVERY) && RR_DELIVERY
#define RR_LOGS_OFF 1
#else
#define RR_LOGS_OFF 0
#endif

#endif /* RR_LOG_H */
