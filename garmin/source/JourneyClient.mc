import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

// Reuses the departure client's OAuth, timeout, 401 retry and shared 429 backoff.
class JourneyRequest extends DirectRequest {
    var kind;var params;var pages=0;var invalid=0;var originNamed=false;var originLabel="Din position";
    function progress(label){if(owner has :setProgress){owner.setProgress(label);}}
    function destination(){return JourneyRules.home();}
    function initialize(view, operation, arguments, generation) {
        DirectRequest.initialize(view,"journey",generation);kind=operation;params=arguments;
    }
    function received(code as Lang.Number, data as Toybox.Communications.ContentType or Null) as Void {
        if(!active()){return;}
        if(stage.equals("originName") && code!=200 && code!=401 && code!=429){originNamed=true;nextPage();return;}
        if(code==-402){if(rows.size()>0){complete({"generatedEpoch"=>started,"journeys"=>rows,"isPartial"=>true,"originLabel"=>originLabel});}else{fail(413);}return;}
        DirectRequest.received(code,data);
    }
    function active(){return owner.active && owner.generation==version && owner.busy;}
    function fail(code){if(active()){owner.onResponse(code,null);}}
    function complete(data){if(active()){owner.onResponse(200,data);}}
    function start(){
        if(kind.equals("origins") && params["q"]==null){
            var choices=[];
            for(var p=0;p<DirectConfig.PROFILES.size();p++){var stations=DirectConfig.PROFILES[p]["stations"];for(var s=0;s<stations.size();s++){if(DirectRules.contains(PlannerConfig.ORIGINS,stations[s]["key"])){choices.add({"key"=>stations[s]["stopAreaGid"],"label"=>stations[s]["shortLabel"]});}}}
            complete({"origins"=>choices});return;
        }
        if(kind.equals("journeys")){
            var chosen=params["destination"];var home=chosen==null?destination():[chosen["latitude"],chosen["longitude"]];var gid=chosen==null?JourneyRules.homeGid():chosen["gid"];if(gid==null && (home[0]==null||home[1]==null)){fail(412);return;}
            var q={"destinationName"=>chosen==null?JourneyRules.homeLabel():chosen["label"],"limit"=>1,"useRealTimeMode"=>true,"dateTime"=>DirectRules.iso(started)};
            if(gid!=null){q["destinationGid"]=gid;}else{q["destinationLatitude"]=home[0];q["destinationLongitude"]=home[1];}
            if(params["originKey"]!=null){q["originGid"]=params["originKey"];originNamed=true;originLabel=params["originLabel"]==null?"Vald hållplats":params["originLabel"];}
            else{q["originLatitude"]=params["lat"];q["originLongitude"]=params["lon"];}
            params=q;
        }
        authenticate();
    }
    function nextPage(){
        if(kind.equals("journeys") && !originNamed){
            stage="originName";progress("Hämtar platsnamn");lastUrl=BASE+"locations/by-coordinates";
            lastParams={"latitude"=>params["originLatitude"],"longitude"=>params["originLongitude"],"radiusInMeters"=>1000,"types"=>"stoparea","limit"=>1};send(lastUrl,lastParams,false);return;
        }
        stage="journeys";progress(kind.equals("journeys")?"Hämtar resor":"Söker platser");
        lastUrl=BASE+(kind.equals("journeys")?"journeys":"locations/by-text");
        lastParams=kind.equals("journeys")?params:{"q"=>params["q"],"limit"=>5};
        if(kind.equals("origins")){lastParams["types"]="stoparea";}
        send(lastUrl,lastParams,false);
    }
    function handleData(data){
        try {
            if(stage.equals("originName")){
                originNamed=true;var nearby=JourneyRules.list(data["results"]);
                if(nearby.size()>0 && nearby[0]["name"] instanceof Lang.String){originLabel="Nära "+nearby[0]["name"];}
                nextPage();return;
            }
            if(!data.hasKey("results") || (data["results"]!=null && !(data["results"] instanceof Lang.Array))){fail(502);return;}
            var results=JourneyRules.list(data["results"]);
            if(kind.equals("destinations")){
                var choices=[];
                for(var n=0;n<results.size();n++){var place=results[n];var gid=place["gid"];
                    var stop=gid instanceof Lang.String && gid.length()==16 && gid.substring(0,4).equals("9021");
                    var address=place["locationType"]!=null && place["locationType"].equals("address");
                    var lat=place["latitude"]==null?null:JourneyRules.coordinate(place["latitude"].toString(),90);
                    var lon=place["longitude"]==null?null:JourneyRules.coordinate(place["longitude"].toString(),180);
                    if(place["name"] instanceof Lang.String && (stop || (address && lat!=null && lon!=null))){choices.add({"label"=>place["name"],"gid"=>stop?gid:null,"latitude"=>lat,"longitude"=>lon});}
                }
                complete({"destinations"=>choices});return;
            }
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
            complete({"generatedEpoch"=>started,"journeys"=>rows,"originLabel"=>originLabel});
        }catch(e){fail(502);}
    }
}
