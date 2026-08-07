/**
 * 음료 섭취량과 수분 환산 계수를 기반으로 실효 수분량을 계산한다.
 */
export function calcEffectiveMl(amountMl: number, factor: number): number {
  return Math.round(amountMl * factor);
}
