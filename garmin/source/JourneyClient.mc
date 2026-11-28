import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

// Reuses the departure client's OAuth, timeout, 401 retry and shared 429 backoff.
class JourneyRequest extends DirectRequest {
    var kind;var params;var pages=0;var invalid=0;
    function destination(){return JourneyRules.home();}
    function initialize(view, operation, arguments, generation) {
        DirectRequest.initialize(view,"journey",generation);kind=operation;params=arguments;
    }
    function received(code as Lang.Number, data as Toybox.Communications.ContentType or Null) as Void {
        if(!active()){return;}
        if(code==-402){if(rows.size()>0){complete({"generatedEpoch"=>started,"journeys"=>rows,"isPartial"=>true});}else{fail(413);}return;}
        DirectRequest.received(code,data);
    }
    function active(){return owner.active && owner.generation==version && owner.busy;}
    function fail(code){if(active()){owner.onResponse(code,null);}}
    function complete(data){if(active()){owner.onResponse(200,data);}}
    function start(){
        if(kind.equals("origins") && params["q"]==null){
            var choices=[];
            for(var p=0;p<DirectConfig.PROFILES.size();p++){var stations=DirectConfig.PROFILES[p]["stations"];for(var s=0;s<stations.size();s++){choices.add({"key"=>stations[s]["stopAreaGid"],"label"=>stations[s]["shortLabel"]});}}
            complete({"origins"=>choices});return;
        }
        if(kind.equals("journeys")){
            var home=destination();if(home[0]==null||home[1]==null){fail(412);return;}
            var q={"destinationLatitude"=>home[0],"destinationLongitude"=>home[1],"destinationName"=>"Hem","limit"=>1,"useRealTimeMode"=>true,"dateTime"=>DirectRules.iso(started)};
            if(params["originKey"]!=null){q["originGid"]=params["originKey"];}
            else{q["originLatitude"]=params["lat"];q["originLongitude"]=params["lon"];}
            params=q;
        }
        authenticate();
    }
    function nextPage(){
        stage="journeys";
        lastUrl=BASE+(kind.equals("journeys")?"journeys":"locations/by-text");
        lastParams=kind.equals("journeys")?params:{"q"=>params["q"],"types"=>"stoparea","limit"=>5};
        send(lastUrl,lastParams,false);
    }
    function handleData(data){
        try {
            if(!data.hasKey("results") || (data["results"]!=null && !(data["results"] instanceof Lang.Array))){fail(502);return;}
            var results=JourneyRules.list(data["results"]);
            if(kind.equals("origins")){
                var choices=[];
                for(var i=0;i<results.size();i++){var x=results[i];var gid=x["gid"];if(gid instanceof Lang.String && gid.length()==16 && gid.substring(0,4).equals("9021") && x["name"] instanceof Lang.String){choices.add({"key"=>gid,"label"=>x["name"]});}}
                complete({"origins"=>choices});return;
            }
            for(var i=0;i<results.size();i++){var j=JourneyRules.normalize(results[i]);if(j==null && results[i]["isDeparted"]!=true && !JourneyRules.cancelled(results[i])){invalid++;}JourneyRules.insert(rows,j,Time.now().value());}
            pages++;
            var next=JourneyRules.dict(data["links"])["next"];
            // Only the documented relative journeys path can receive the bearer token.
            if(pages<3 && rows.size()<3 && results.size()>0 && next instanceof Lang.String && next.length()>9 && next.substring(0,9).equals("journeys?")){
                lastUrl=BASE+next;lastParams={};send(lastUrl,lastParams,false);return;
            }
            if(rows.size()==0 && invalid>0){fail(502);return;}
            complete({"generatedEpoch"=>started,"journeys"=>rows});
        }catch(e){fail(502);}
    }
}
