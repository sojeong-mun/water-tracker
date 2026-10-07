package com.watertracker.stats;

public final class GroupJudge {

    /** 수동 목표를 100ml까지 낮춰 랭킹·내기를 쉽게 이기는 것을 막는 하한 (스펙 3.1). */
    public static final int GROUP_MIN_GOAL_ML = 1000;

    private GroupJudge() {
    }

    public static int judgedGoal(Integer snapshotMl, int currentGoalMl) {
        return Math.max(snapshotMl != null ? snapshotMl : currentGoalMl, GROUP_MIN_GOAL_ML);
    }

    public static double rate(long totalMl, int goalMl) {
        return Math.min(1.0, (double) totalMl / goalMl);
    }

    /** 99.6%를 100%로 보여 주면 미달성인데 달성처럼 보이므로 내림한다. 1e-9는 0.29*100 같은 부동소수 오차 보정. */
    public static int percent(double rate) {
        return (int) Math.floor(rate * 100 + 1e-9);
    }
}
