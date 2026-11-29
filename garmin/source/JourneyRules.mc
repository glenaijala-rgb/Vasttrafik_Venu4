import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

// No location or home address is persisted in the traffic caches.
module JourneyRules {
    function coordinate(text, limit) {
        if(!(text instanceof Lang.String) || text.length()==0) { return null; }
        var dots=0;var digits=0;
        for(var i=0;i<text.length();i++) {
            var c=text.substring(i,i+1);
            if(c.equals(".")){dots++;if(dots>1){return null;}}
            else if(c.equals("-") && i==0){}
            else if("0123456789".find(c)==null){return null;}else{digits++;}
        }
        if(digits==0){return null;}
        var v=text.toFloat(); if(v==null || v < -limit || v > limit){return null;} return v;
    }
    function home() { return [coordinate(Application.Properties.getValue("HomeLatitude"),90),coordinate(Application.Properties.getValue("HomeLongitude"),180)]; }
    function homeGid(){var g=Application.Properties.getValue("HomeGid");return g instanceof Lang.String && g.length()==16 && g.substring(0,4).equals("9021")?g:null;}
    function homeLabel(){var label=Application.Properties.getValue("HomeLabel");return label instanceof Lang.String && label.length()>0?label:homeValid()?"Sparad hemadress":"Välj hemadress";}
    function homeValid() {var h=home(); return homeGid()!=null || (h[0]!=null && h[1]!=null);}
    function dict(x) {return x instanceof Lang.Dictionary ? x : {};}
    function list(x) {return x instanceof Lang.Array ? x : [];}
    function cancelled(x) {return x["isCancelled"]==true || x["isPartCancelled"]==true || x["isDepartureCancelled"]==true || x["isArrivalCancelled"]==true;}
    function stamp(x, arrival) {
        x=dict(x);
        var keys=arrival?["estimatedOtherwisePlannedArrivalTime","estimatedArrivalTime","plannedArrivalTime","estimatedOtherwisePlannedTime","estimatedTime","plannedTime"]:["estimatedOtherwisePlannedDepartureTime","estimatedDepartureTime","plannedDepartureTime","estimatedOtherwisePlannedTime","estimatedTime","plannedTime"];
        for(var i=0;i<keys.size();i++){if(x[keys[i]]!=null){return DirectRules.epoch(x[keys[i]]);}} return null;
    }
    function name(x) {
        x=dict(x);var s=dict(x["realtimeStopPoint"]);if(s["name"]==null){s=dict(x["stopPoint"]);}
        if(s["name"]!=null){return s["name"];}
        if(x["name"]!=null){return x["name"];}
        s=dict(x["address"]);return s["name"]==null?"":s["name"];
    }
    function stopArea(x) {
        x=dict(x);var stop=dict(x["realtimeStopPoint"]);if(stop.size()==0){stop=dict(x["stopPoint"]);}
        var area=dict(stop["stopArea"])["gid"];if(area==null){area=dict(x["stopArea"])["gid"];}
        return area;
    }
    function totalMinutes(route) {
        var a=route["departureEpoch"];var b=route["arrivalEpoch"];
        return a==null || b==null || b<a?"?":Toybox.Math.ceil((b-a)/60.0).toNumber().toString();
    }
    function step(x, walk, index) {
        if(!(x instanceof Lang.Dictionary) || cancelled(x)){return null;}
        var o=dict(x["origin"]); var d=dict(x["destination"]);
        if(cancelled(o)||cancelled(d)){return null;}
        var a=stamp(o,false);if(a==null){a=stamp(x,false);}
        var b=stamp(d,true);if(b==null){b=stamp(x,true);}
        var line=walk?"Gå":DirectRules.line(x);
        if(a==null||b==null||b<a||line==null){return null;}
        var meters=x["distanceInMeters"];if(meters==null){meters=x["estimatedDistanceInMeters"];}
        if(!(meters instanceof Lang.Number) || meters<0){meters=null;}
        return {"kind"=>walk?"walk":"ride","line"=>line,"from"=>name(o),"to"=>name(d),"fromArea"=>stopArea(o),"toArea"=>stopArea(d),"departureEpoch"=>a,"arrivalEpoch"=>b,"meters"=>walk?meters:null,"index"=>x["journeyLegIndex"]==null?index:x["journeyLegIndex"]};
    }
    function normalize(j) {
        if(!(j instanceof Lang.Dictionary)||cancelled(j)||j["isDeparted"]==true){return null;}
        var steps=[];var legs=list(j["tripLegs"]);
        for(var i=0;i<legs.size();i++){
            var l=legs[i];var mode=dict(dict(l["serviceJourney"])["line"])["transportMode"];
            var walk=(mode!=null && mode.equals("walk")) || (DirectRules.line(l)==null && l["estimatedDistanceInMeters"]!=null);
            var s=step(l,walk,i);if(s==null){return null;}steps.add(s);
        }
        var links=list(j["connectionLinks"]);
        for(var k=0;k<links.size();k++){var s=step(links[k],true,k);if(s==null){return null;}steps.add(s);}
        var keys=["departureAccessLink","arrivalAccessLink","destinationLink"];
        for(var n=0;n<keys.size();n++){if(j[keys[n]]!=null){var s=step(j[keys[n]],true,n==0?-1:999);if(s==null){return null;}steps.add(s);}}
        if(steps.size()==0){return null;}
        for(var a=1;a<steps.size();a++){var b=a;while(b>0 && steps[b]["index"]<steps[b-1]["index"]){var t=steps[b];steps[b]=steps[b-1];steps[b-1]=t;b--;}}
        var rides=0;var first=null;var last=null;var distance=0;var unknown=false;
        for(var q=0;q<steps.size();q++){
            var s=steps[q];if(q>0 && s["departureEpoch"]<steps[q-1]["arrivalEpoch"]){return null;}
            if(s["kind"].equals("ride")){rides++;if(first==null){first=s;}last=s;}
            else if(s["meters"]==null){unknown=true;}else{distance+=s["meters"];}
        }
        return {"departureEpoch"=>steps[0]["departureEpoch"],"arrivalEpoch"=>steps[steps.size()-1]["arrivalEpoch"],"boardEpoch"=>first==null?steps[0]["departureEpoch"]:first["departureEpoch"],"line"=>first==null?"Gå":first["line"],"boardStop"=>first==null?steps[0]["from"]:first["from"],"alightStop"=>last==null?"":last["to"],"changes"=>rides>0?rides-1:0,"walkMeters"=>unknown?null:distance,"steps"=>steps};
    }
    function same(a,b) {
        var x=a["steps"];var y=b["steps"];if(x.size()!=y.size()){return false;}
        for(var i=0;i<x.size();i++){for(var k=0;k<6;k++){var key=["kind","line","from","to","departureEpoch","arrivalEpoch"][k];if(!x[i][key].equals(y[i][key])){return false;}}}return true;
    }
    function insert(rows,j,now) {
        if(j==null || j["departureEpoch"]<now){return;}
        for(var k=0;k<rows.size();k++){if(same(rows[k],j)){return;}}
        rows.add(j);
        for(var i=rows.size()-1;i>0;i--){var a=rows[i];var b=rows[i-1];if(a["arrivalEpoch"]<b["arrivalEpoch"] || (a["arrivalEpoch"]==b["arrivalEpoch"] && a["changes"]<b["changes"])){rows[i]=b;rows[i-1]=a;}else{break;}}
        if(rows.size()>3){rows.remove(rows[3]);}
    }
}
