using System;
using System.IO;
using System.Globalization;
using TaleWorlds.CampaignSystem;
using TaleWorlds.CampaignSystem.Party;
using TaleWorlds.CampaignSystem.MapEvents;
using TaleWorlds.CampaignSystem.Encounters;
using TaleWorlds.Core;
using TaleWorlds.MountAndBlade;
[assembly:System.Reflection.AssemblyVersion("0.0.4.0")]
namespace CUEncounterLab {
 public sealed class SubModule : MBSubModuleBase {
  protected override void OnGameStart(Game game, IGameStarter starter) {
   base.OnGameStart(game,starter);
   var c=starter as CampaignGameStarter;
   if(c!=null)c.AddBehavior(new EncounterObserver());
  }
 }
 internal sealed class EncounterObserver : CampaignBehaviorBase {
  const int MaxRows=480, MaxScan=4096, MaxDetails=24;
  readonly string session=Guid.NewGuid().ToString("N");
  int rows; bool stopped, pendingPostBattle;
  MapEvent tracked;
  static string S(string s){return Uri.EscapeDataString(s??"none");}
  static string F(double n){return n.ToString("R",CultureInfo.InvariantCulture);}
  public override void SyncData(IDataStore store){}
  public override void RegisterEvents(){
   CampaignEvents.OnSessionLaunchedEvent.AddNonSerializedListener(this,OnSession);
   CampaignEvents.OnGameLoadFinishedEvent.AddNonSerializedListener(this,OnLoad);
   CampaignEvents.HourlyTickEvent.AddNonSerializedListener(this,OnHourly);
   CampaignEvents.OnPartyEncounterEvent.AddNonSerializedListener(this,OnEncounter);
   CampaignEvents.MapEventStarted.AddNonSerializedListener(this,OnBattleStart);
   CampaignEvents.MapEventEnded.AddNonSerializedListener(this,OnBattleEnd);
  }
  bool Ready {get{return !stopped&&rows<MaxRows&&Campaign.Current!=null;}}
  void Write(string data){
   if(!Ready)return;
   try {
    string dir=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"BannerlordResearchLab","Encounter-observations-v040");
    Directory.CreateDirectory(dir);
    string file=Path.Combine(dir,"session-"+session+".log");
    File.AppendAllText(file,"seq="+(rows+1)+" hours="+F(CampaignTime.Now.ToHours)+" "+data+Environment.NewLine);
    rows++;
   }catch{stopped=true;}
  }
  void Guard(Action action){if(!Ready)return;try{action();}catch(Exception e){Write("kind=error type="+S(e.GetType().Name));}}
  void Snapshot(string reason){
   var main=MobileParty.MainParty;
   if(main==null||!main.IsActive||main.MemberRoster==null)return;
   var models=Campaign.Current.Models;
   Write("kind=main reason="+reason+" healthy="+main.MemberRoster.TotalHealthyCount+" wounded="+main.MemberRoster.TotalWounded+
    " mode="+Campaign.Current.TimeControlMode+" map_event="+(main.MapEvent!=null)+" encounter="+PlayerEncounter.IsActive+
    " visibility_model="+S(models.MapVisibilityModel.GetType().FullName)+" diplomacy_model="+S(models.DiplomacyModel.GetType().FullName));
  }
  void VisibleSample(string reason){
   var main=MobileParty.MainParty;
   if(main==null||!main.IsActive||main.MapFaction==null||main.MemberRoster==null||main.CurrentSettlement!=null||main.IsCurrentlyAtSea||main.MapEvent!=null||main.Army!=null||PlayerEncounter.IsActive)return;
   int scanned=0,details=0;
   bool complete=true;
   foreach(var p in MobileParty.All){
    if(!Ready||scanned>=MaxScan||details>=MaxDetails){complete=false;break;}
    scanned++;
    if(p==null||p==main||!p.IsActive||!p.IsVisible||!p.IsInspected)continue;
    if(!EvidencePolicy.MayReadDetails(true,true,true,false,p.CurrentSettlement==null))continue;
    if(p.MapFaction==null)continue;
    bool war=FactionManager.IsAtWarAgainstFaction(main.MapFaction,p.MapFaction);
    // Never log hidden/uninspected parties; never select, rank or move toward targets.
    if(!EvidencePolicy.MayReportCandidate(true,true,war,!p.IsCurrentlyAtSea,p.MapEvent==null,p.Army==null))continue;
    if(p.MemberRoster==null||!EvidencePolicy.MayCompare(main.MemberRoster.TotalHealthyCount,p.MemberRoster.TotalHealthyCount,p.MemberRoster.TotalWounded))continue;
    Write("kind=visible_hostile reason="+reason+" party="+S(p.StringId)+" name="+S(p.Name.ToString())+
     " faction="+S(p.MapFaction.StringId)+" healthy="+p.MemberRoster.TotalHealthyCount+" wounded="+p.MemberRoster.TotalWounded+" bandit="+p.IsBandit);
    details++;
   }
   Write("kind=sample_end reason="+reason+" reports="+details+" complete="+complete);
  }
  void Sample(string reason){Guard(()=>{Snapshot(reason);VisibleSample(reason);});}
  void OnSession(CampaignGameStarter starter){Sample("session");}
  void OnLoad(){Sample("loaded");}
  void OnHourly(){Guard(()=>{Snapshot(pendingPostBattle?"hourly_after_end":"hourly");pendingPostBattle=false;VisibleSample("hourly");});}
  static bool MainIn(PartyBase a,PartyBase b){var m=MobileParty.MainParty;return m!=null&&(a==m.Party||b==m.Party);}
  void OnEncounter(PartyBase a,PartyBase b){if(!MainIn(a,b))return;Guard(()=>{
   var m=MobileParty.MainParty;
   var e=PlayerEncounter.Current;
   var other=PlayerEncounter.EncounteredParty;
   var eventOther=a==m.Party?b:a;
   // Actual native encounter may not yet exist at event dispatch. Never infer it from arguments.
   Write("kind=encounter_event active="+PlayerEncounter.IsActive+" current_matches_event="+(e!=null&&other!=null&&other==eventOther));
   Snapshot("encounter_event");
  });}
  void OnBattleStart(MapEvent e,PartyBase a,PartyBase b){if(e==null||!MainIn(a,b))return;Guard(()=>{tracked=e;Write("kind=battle_start naval="+e.IsNavalMapEvent);Snapshot("battle_start");});}
  void OnBattleEnd(MapEvent e){if(e==null||e!=tracked)return;Guard(()=>{Write("kind=battle_end_event finalized="+e.IsFinalized);Snapshot("battle_end_event");tracked=null;pendingPostBattle=true;});}
 }
}

