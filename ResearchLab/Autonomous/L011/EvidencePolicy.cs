using System;
namespace CUEncounterLab {
 public static class EvidencePolicy {
  // These are conservative research gates, not game-defined combat suitability.
  public static bool MayReadDetails(bool active,bool visible,bool inspected,bool self,bool outsideSettlement) {
   return active && visible && inspected && !self && outsideSettlement;
  }
  public static bool MayReportCandidate(bool details,bool knownFaction,bool hostile,bool sameLand,bool freeOfBattle,bool noArmy) {
   return details && knownFaction && hostile && sameLand && freeOfBattle && noArmy;
  }
  public static bool MayCompare(int mainHealthy,int otherHealthy,int otherWounded) {
   return mainHealthy>0 && otherHealthy>0 && otherWounded>=0;
  }
 }
}

