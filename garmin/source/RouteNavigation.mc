// Pure navigation logic, independent of device and network.
class RouteNavigation {
    var steps=[];
    var offset=0;
    var follow=true;
    var visible=2;
    var start;
    var end;
    function initialize(route){
        start=route["departureEpoch"];end=route["arrivalEpoch"];
        var previous=start;
        var legs=route["steps"];
        for(var i=0;i<legs.size();i++){
            var s=legs[i];var a=s["departureEpoch"];var b=s["arrivalEpoch"];
            if(previous!=null && a!=null && a>previous){
                steps.add({"kind"=>"wait","line"=>"","from"=>s["from"],"to"=>"","departureEpoch"=>previous,"arrivalEpoch"=>a,"meters"=>null});
            }
            steps.add(s);
            previous=b;
        }
        if(previous!=null && end!=null && end>previous){
            steps.add({"kind"=>"wait","line"=>"","from"=>"","to"=>"","departureEpoch"=>previous,"arrivalEpoch"=>end,"meters"=>null});
        }
    }
    function sameStopTransfer(index){
        var leg=steps[index];if(!leg["kind"].equals("walk")){return false;}
        // Only intermediate links; never hide access or final walks.
        var before=index-1;while(before>=0 && steps[before]["kind"].equals("wait")){before--;}
        var after=index+1;while(after<steps.size() && steps[after]["kind"].equals("wait")){after++;}
        if(before<0 || after>=steps.size() || !steps[before]["kind"].equals("ride") || !steps[after]["kind"].equals("ride")){return false;}
        var a=leg["fromArea"];var b=leg["toArea"];
        if(a!=null && b!=null){return a.equals(b);}
        a=leg["from"];b=leg["to"];
        return a!=null && b!=null && a.length()>0 && a.equals(b);
    }
    function clamp(value){
        var last=steps.size()-visible;
        if(last<0){last=0;}
        if(value<0){return 0;}
        if(value>last){return last;}
        return value;
    }
    function activeIndex(t){
        if(steps.size()==0 || (start!=null && t<start) || (end!=null && t>=end)){return -1;}
        for(var i=0;i<steps.size();i++){
            var a=steps[i]["departureEpoch"];var b=steps[i]["arrivalEpoch"];
            if(a!=null && b!=null && a<=t && t<b){return i;}
        }
        return -1;
    }
    function fraction(t){
        if(t==null || start==null || end==null || end<=start){return null;}
        if(t<=start){return 0.0;}
        if(t>=end){return 1.0;}
        return (t-start)*1.0/(end-start);
    }
    function jump(t){
        follow=true;
        if(end!=null && t>=end){offset=clamp(steps.size()-1);return;}
        var i=activeIndex(t);
        if(i>=0){offset=clamp(i);return;}
        for(var j=0;j<steps.size();j++){
            var a=steps[j]["departureEpoch"];
            if(a!=null && a>t){offset=clamp(j);return;}
        }
        offset=0;
    }
    function scroll(delta){follow=false;offset=clamp(offset+delta);}
    function tick(t){if(follow){jump(t);}}
    function phase(t){
        if(start!=null && t<start){return "Före start";}
        if(end!=null && t>=end){return "Planerad ankomst passerad";}
        if(activeIndex(t)<0){return "Tid ej säker";}
        return "Enligt resplan";
    }
}
