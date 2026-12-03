/* Mode du fast scan, cle exp_mode du CoreRR.cfg : 0 = hold, 1 = hold_shine,
 * 2 = all (0 par defaut). Regle a l execution, plus au compilateur. */
enum { RR_EXP_HOLD = 0, RR_EXP_HOLD_SHINE = 1, RR_EXP_ALL = 2 };

void exp_tick(void);
void exp_set_mode_from_config(int mode);

