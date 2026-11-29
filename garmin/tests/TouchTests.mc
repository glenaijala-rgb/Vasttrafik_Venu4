import Toybox.Test;
import Toybox.WatchUi;
class TestTouchEvent {
    var point;function initialize(x,y){point=[x,y];}function getCoordinates(){return point;}
}
class TestEnterEvent {function getKey(){return WatchUi.KEY_ENTER;}}
class TouchDepartureProbe extends DeparturesDelegate {
    var switches=0;var journeys=0;
    function initialize(v){DeparturesDelegate.initialize(v,null);}
    function switchProfile(){switches++;}
    function openJourney(){journeys++;}
}
class TouchJourneyViewProbe {
    var taps=0;var refreshes=0;
    function tap(x,y,w,h){taps++;return true;}
    function forceRefresh(){refreshes++;}
}
// Duck-typed input doubles reproduce behavior-before-input dispatch.
(:test, :typecheck(false))
function touchSelectionMustReachCoordinates(logger){
    var v=new DeparturesView(null);var d=new TouchDepartureProbe(v);
    for(var i=0;i<2;i++){
        v.width=i==0?390:454;v.height=v.width;
        // Garmin invokes the behavior first, then the raw input only if unhandled.
        if(!d.onSelect()){d.onTap(new TestTouchEvent(v.width*0.69,v.height-50));}
        Test.assert(d.journeys==i+1);Test.assert(d.switches==i);
        if(!d.onSelect()){d.onTap(new TestTouchEvent(v.width*0.34,v.height-50));}
        Test.assert(d.switches==i+1);
    }
    Test.assert(d.onKey(new TestEnterEvent()));Test.assert(d.switches==3);
    var j=new TouchJourneyViewProbe();var input=new TransitDelegate(j);
    if(!input.onSelect()){input.onTap(new TestTouchEvent(220,160));}
    Test.assert(j.taps==1);Test.assert(j.refreshes==0);
    Test.assert(input.onKey(new TestEnterEvent()));Test.assert(j.refreshes==1);
    return true;
}
