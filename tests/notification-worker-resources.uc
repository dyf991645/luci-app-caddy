'use strict';
import {readfile,writefile,lsdir} from 'fs';

// Loaded by the actual worker each round; all configuration/state is a /tmp fixture.
return function(options) {
 return {check:function() {
  let path=options.root+'/resource-state.json';
  let state=json(readfile(path) || '{"round":0}');
  let now=time()+state.round;
  let store=loadfile(options.modules+'/uci-store.uc')()({root:options.root,confdir:options.root,savedir:options.root});
  let result=loadfile(options.modules+'/notifications.uc')()({root:options.root,store,now,certificate_module:options.modules+'/certificates.uc',certificate_options:{root:options.root}}).check();
  assert(result.ok && result.last_check==now,'each round reads fresh notification state');
  let fds=length(lsdir('/proc/self/fd'));
  let rss=+match(readfile('/proc/self/status'),/VmRSS:[[:blank:]]+([0-9]+)/)[1];
  if(state.round==16) {state.fds=fds;state.rss=rss;}
  if(state.round>16) {
   assert(fds<=state.fds+8,'worker file descriptors stay bounded');
   assert(rss<=state.rss+2048,'worker resident memory stays bounded');
  }
  if(++state.round==128) {
   printf('PASS 128 worker rounds: fds %d -> %d, RSS %d -> %d KiB\n',state.fds,fds,state.rss,rss);
   exit(0);
  }
  assert(writefile(path,sprintf('%J',state))!=null,'save resource sample');
  return {...result,interval:0.01};
 }};
};
