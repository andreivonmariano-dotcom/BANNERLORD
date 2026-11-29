using System;using CUEncounterLab;
class Test {
 static int n;
 static void Check(bool ok,string name){if(!ok)throw new Exception(name);n++;}
 static int Main(){
  for(int i=0;i<32;i++){bool a=(i&1)!=0,v=(i&2)!=0,j=(i&4)!=0,s=(i&8)!=0,o=(i&16)!=0;Check(EvidencePolicy.MayReadDetails(a,v,j,s,o)==(i==23),"detail "+i);}
  for(int i=0;i<64;i++){Check(EvidencePolicy.MayReportCandidate((i&1)!=0,(i&2)!=0,(i&4)!=0,(i&8)!=0,(i&16)!=0,(i&32)!=0)==(i==63),"candidate "+i);}
  Check(EvidencePolicy.MayCompare(59,10,0),"valid");Check(!EvidencePolicy.MayCompare(0,10,0),"no main");Check(!EvidencePolicy.MayCompare(59,0,0),"no opponent");Check(!EvidencePolicy.MayCompare(59,10,-1),"bad count");
  Console.WriteLine("PASS "+n+"/"+n);return 0;
 }
}

