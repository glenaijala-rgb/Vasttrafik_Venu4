import Toybox.Test;

function routeFixture(){
    return {"departureEpoch"=>100,"arrivalEpoch"=>500,"steps"=>[
        {"kind"=>"walk","departureEpoch"=>100,"arrivalEpoch"=>140,"from"=>"A","to"=>"B","meters"=>100},
        {"kind"=>"ride","line"=>"25","departureEpoch"=>160,"arrivalEpoch"=>300,"from"=>"B","to"=>"C"},
        {"kind"=>"ride","line"=>"52","departureEpoch"=>330,"arrivalEpoch"=>450,"from"=>"C","to"=>"D"},
        {"kind"=>"walk","departureEpoch"=>450,"arrivalEpoch"=>500,"from"=>"D","to"=>"Hem","meters"=>200}
    ]};
}
(:test)
function routeWaitAndActive(logger){
    var n=new RouteNavigation(routeFixture());
    Test.assertEqual(n.steps.size(),6);
    Test.assertEqual(n.steps[1]["kind"],"wait");
    Test.assertEqual(n.activeIndex(99),-1);
    Test.assertEqual(n.activeIndex(140),1);
    Test.assertEqual(n.activeIndex(160),2);
    Test.assertEqual(n.activeIndex(300),3);
    Test.assertEqual(n.activeIndex(500),-1);
    return true;
}
(:test)
function routeScrollAndFollow(logger){
    var n=new RouteNavigation(routeFixture());
    n.jump(165);Test.assertEqual(n.offset,2);
    n.scroll(-100);Test.assertEqual(n.offset,0);
    n.tick(400);Test.assertEqual(n.offset,0);
    n.scroll(100);Test.assertEqual(n.offset,4);
    n.jump(175);Test.assertEqual(n.offset,2);
    n.tick(340);Test.assertEqual(n.offset,4);
    n.tick(600);Test.assertEqual(n.offset,4);
    return true;
}
(:test)
function routeRuler(logger){
    var n=new RouteNavigation(routeFixture());
    Test.assertEqual(n.fraction(0),0.0);
    Test.assertEqual(n.fraction(200),0.25);
    Test.assertEqual(n.fraction(300),0.5);
    n.scroll(3);Test.assertEqual(n.fraction(300),0.5);
    Test.assertEqual(n.fraction(700),1.0);
    Test.assert(n.fraction(null)==null);
    return true;
}
(:test)
function routeShort(logger){
    var n=new RouteNavigation({"departureEpoch"=>100,"arrivalEpoch"=>140,"steps"=>[
        {"kind"=>"walk","departureEpoch"=>100,"arrivalEpoch"=>140,"from"=>"A","to"=>"Hem"}
    ]});
    n.scroll(100);Test.assertEqual(n.offset,0);
    n.jump(110);Test.assertEqual(n.activeIndex(110),0);
    n.jump(140);Test.assertEqual(n.offset,0);
    return true;
}
(:test)
function routeMissingTimes(logger){
    var n=new RouteNavigation({"departureEpoch"=>100,"arrivalEpoch"=>300,"steps"=>[
        {"kind"=>"walk","departureEpoch"=>100,"arrivalEpoch"=>null,"from"=>"A","to"=>"B"},
        {"kind"=>"ride","departureEpoch"=>150,"arrivalEpoch"=>300,"from"=>"B","to"=>"Hem"}
    ]});
    Test.assertEqual(n.activeIndex(130),-1);
    Test.assertEqual(n.phase(130),"Tid ej säker");
    Test.assertEqual(n.activeIndex(150),1);
    return true;
}
(:test)
function routeMidnight(logger){
    var n=new RouteNavigation({"departureEpoch"=>86300,"arrivalEpoch"=>86500,"steps"=>[
        {"kind"=>"ride","departureEpoch"=>86300,"arrivalEpoch"=>86500}
    ]});
    Test.assertEqual(n.fraction(86400),0.5);
    Test.assertEqual(n.activeIndex(86400),0);
    Test.assertEqual(n.activeIndex(86500),-1);
    return true;
}

(:test)
function routeTransferAndTotalDuration(logger){
    var r={"departureEpoch"=>100,"arrivalEpoch"=>700,"steps"=>[
        {"kind"=>"ride","departureEpoch"=>100,"arrivalEpoch"=>250},
        {"kind"=>"walk","departureEpoch"=>250,"arrivalEpoch"=>300,"from"=>"Centralen","to"=>"Centralen","fromArea"=>"9021000000000001","toArea"=>"9021000000000001","meters"=>80},
        {"kind"=>"ride","departureEpoch"=>400,"arrivalEpoch"=>700}
    ]};
    var n=new RouteNavigation(r);Test.assert(n.sameStopTransfer(1));Test.assert(n.steps[1]["arrivalEpoch"]==300);Test.assert(n.steps[2]["kind"].equals("wait"));
    Test.assert(JourneyRules.totalMinutes(r).equals("10"));
    r["steps"][1]["toArea"]="9021000000000002";n=new RouteNavigation(r);Test.assert(!n.sameStopTransfer(1));
    r["steps"][1]["fromArea"]=null;r["steps"][1]["toArea"]=null;n=new RouteNavigation(r);Test.assert(n.sameStopTransfer(1));
    r["steps"][1]["to"]="Annan hållplats";n=new RouteNavigation(r);Test.assert(!n.sameStopTransfer(1));
    n=new RouteNavigation(routeFixture());Test.assert(!n.sameStopTransfer(0));Test.assert(!n.sameStopTransfer(n.steps.size()-1));
    return true;
}
