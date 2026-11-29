import Toybox.Test;
import Toybox.Time;
(:test)
function journeyLiveNormalization(logger) {
    var data=JourneyFixtures.rows();
    for(var i=0;i<data.size();i++){
        var j=JourneyRules.normalize(data[i]);
        if(i==2){Test.assert(j==null);continue;}
        Test.assert(j!=null);
        Test.assert(j["steps"].size()>=3);Test.assert(j["steps"][j["steps"].size()-1]["kind"].equals("walk"));
        Test.assert(j["arrivalEpoch"]==JourneyRules.stamp(data[i]["arrivalAccessLink"],true));
        Test.assert(j["boardEpoch"]>=j["departureEpoch"]);
    }
    return true;
}
(:test)
function journeyRejectsInvalidLegs(logger) {
    var j=JourneyFixtures.rows()[0];j["tripLegs"][0]["isCancelled"]=true;Test.assert(JourneyRules.normalize(j)==null);
    j=JourneyFixtures.rows()[0];j["arrivalAccessLink"]["destination"]={};j["arrivalAccessLink"]["estimatedOtherwisePlannedArrivalTime"]=null;j["arrivalAccessLink"]["estimatedArrivalTime"]=null;j["arrivalAccessLink"]["plannedArrivalTime"]=null;
    Test.assert(JourneyRules.normalize(j)==null);
    Test.assert(JourneyRules.coordinate("57.6junk",90)==null);Test.assert(JourneyRules.coordinate("",90)==null);Test.assert(JourneyRules.coordinate("91",90)==null);
    Test.assert(JourneyRules.coordinate("57.6",90)!=null);return true;
}
(:test)
function journeyWalkingAndRanking(logger){
    var raw={"destinationLink"=>{"origin"=>{"name"=>"A","plannedTime"=>"2026-11-28T10:00:00Z"},"destination"=>{"name"=>"B","plannedTime"=>"2026-11-28T10:05:00Z"},"distanceInMeters"=>300}};
    var j=JourneyRules.normalize(raw);Test.assert(j!=null);Test.assert(j["changes"]==0);Test.assert(j["walkMeters"]==300);
    var rows=[];JourneyRules.insert(rows,j,0);JourneyRules.insert(rows,JourneyRules.normalize(raw),0);Test.assert(rows.size()==1);
    rows=[];JourneyRules.insert(rows,j,j["departureEpoch"]+1);Test.assert(rows.size()==0);return true;
}
class JourneyTestOwner {
    var active=true;var busy=true;var generation=7;var code=null;var data=null;
    function onResponse(c,d){code=c;data=d;busy=false;}
}
class JourneyTestRequest extends JourneyRequest {
    var sends=0;
    function initialize(o){JourneyRequest.initialize(o,"journeys",{},7);}
    function send(url,parameters,isToken){sends++;}
}
(:test)
function journeyRequestIsolationAndPaging(logger){
    var o=new JourneyTestOwner();var r=new JourneyTestRequest(o);r.stage="journeys";
    r.handleData({"results"=>[],"links"=>{"next"=>"https://example.invalid"}});Test.assert(o.code==200);Test.assert(r.sends==0);
    o=new JourneyTestOwner();r=new JourneyTestRequest(o);o.generation++;r.fail(502);Test.assert(o.code==null);
    o=new JourneyTestOwner();r=new JourneyTestRequest(o);r.stage="journeys";r.received(429,null);Test.assert(o.code==429);Test.assert(DirectAuth.blockedUntil>Time.now().value());DirectAuth.blockedUntil=0;
    return true;
}
(:test)
function journeyUiNavigationAndLateResponse(logger){
    var v=new TransitView();v.rows=[JourneyRules.normalize(JourneyFixtures.rows()[0])];v.response={"generatedEpoch"=>1};
    v.tap(227,180,454,454);Test.assert(v.routeNav!=null);v.scroll(1);Test.assert(!v.routeNav.follow);
    v.forceRefresh();Test.assert(v.routeNav.follow);v.closeRoute();Test.assert(v.routeNav==null);Test.assert(v.offset==0);
    v.active=true;v.requestGeneration=0;v.generation=1;v.requestPage=2;v.requestKind="journeys";
    v.onResponse(200,{"generatedEpoch"=>2,"journeys"=>[]});Test.assert(v.rows.size()==1);
    Test.assert(JourneyRules.coordinate("-.",90)==null);return true;
}
(:test)
function journeyOversizeRetainsOnlyCompletedPages(logger){
    var o=new JourneyTestOwner();var r=new JourneyTestRequest(o);r.rows=[JourneyRules.normalize(JourneyFixtures.rows()[0])];
    r.received(-402,null);Test.assert(o.code==200);Test.assert(o.data["isPartial"]==true);Test.assert(o.data["journeys"].size()==1);
    o=new JourneyTestOwner();r=new JourneyTestRequest(o);r.received(-402,null);Test.assert(o.code==413);return true;
}

(:test)
function journeyLocationStatus(logger){
    var v=new TransitView();Test.assert(v.fromText().equals("Från: automatisk position"));
    v.gpsActive=true;v.gpsStarted=nowSeconds();Test.assert(v.fromText().equals("Från: söker position"));
    Test.assert(v.activityText().find("Söker GPS")!=null);
    v.gpsActive=false;v.fix=[57.0,12.0];v.originLabel="Nära Testhållplats, Teststad";
    Test.assert(v.fromText().equals("Från: Nära Testhållplats"));
    v.setOrigin("9021000000000001","Annan hållplats");Test.assert(v.fromText().equals("Från: Annan hållplats"));
    v.busy=true;v.requestStarted=nowSeconds();v.setProgress("Hämtar resor");Test.assert(v.activityText().find("Hämtar resor")!=null);
    return true;
}
(:test)
function journeyDestinationSearchAndOriginFallback(logger){
    var o=new JourneyTestOwner();var r=new JourneyTestRequest(o);r.kind="destinations";
    r.handleData({"results"=>[
        {"name"=>"Testadress 1","locationType"=>"address","latitude"=>57.0,"longitude"=>12.0},
        {"name"=>"Ogiltig adress","locationType"=>"address","latitude"=>95.0,"longitude"=>12.0},
        {"name"=>"Testhållplats","gid"=>"9021000000000001"}
    ]});
    Test.assert(o.code==200);Test.assert(o.data["destinations"].size()==2);
    Test.assert(o.data["destinations"][0]["gid"]==null);
    o=new JourneyTestOwner();r=new JourneyTestRequest(o);r.stage="originName";
    r.received(500,null);Test.assert(r.originNamed);Test.assert(r.sends==1);Test.assert(o.code==null);
    o=new JourneyTestOwner();r=new JourneyTestRequest(o);r.stage="originName";
    r.handleData({"results"=>[{"name"=>"Testhållplats"}]});
    Test.assert(r.originLabel.equals("Nära Testhållplats"));Test.assert(r.sends==1);
    return true;
}

class PlannerTestRequest extends JourneyRequest {
    function initialize(o,args){JourneyRequest.initialize(o,"journeys",args,7);}
    function authenticate(){}
}
(:test)
function plannerPresetsKeepPrivateDefault(logger){
    var v=new TransitView();var home=JourneyRules.homeLabel();
    Test.assert(v.destinationLabel().equals(home));
    v.setHome(PlannerConfig.DESTINATIONS[1]);Test.assert(v.destinationLabel().equals("Brunnsparken"));
    Test.assert(JourneyRules.homeLabel().equals(home));
    var fresh=new TransitView();Test.assert(fresh.destinationLabel().equals(home));
    v.setHome(null);Test.assert(v.destinationLabel().equals(home));
    var o=new JourneyTestOwner();var r=new PlannerTestRequest(o,{"originKey"=>"9021014012222000","destination"=>PlannerConfig.DESTINATIONS[2]});r.start();
    Test.assert(r.params["destinationGid"].equals(PlannerConfig.DESTINATIONS[2]["gid"]));Test.assert(r.params["destinationName"].equals("Järntorget"));
    var origins=new JourneyRequest(o,"origins",{},7);origins.start();Test.assert(o.code==200);Test.assert(o.data["origins"].size()==2);
    for(var i=0;i<o.data["origins"].size();i++){Test.assert(!o.data["origins"][i]["key"].equals("9021014012221000"));}
    return true;
}
