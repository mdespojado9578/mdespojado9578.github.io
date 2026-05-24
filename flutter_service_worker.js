'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {".git/COMMIT_EDITMSG": "046df61d55494bbbe23c505411444e08",
".git/config": "369ec6dae6a40b04f599f75c1f856888",
".git/description": "a0a7c3fff21f2aea3cfa1d0316dd816c",
".git/HEAD": "cf7dd3ce51958c5f13fece957cc417fb",
".git/hooks/applypatch-msg.sample": "ce562e08d8098926a3862fc6e7905199",
".git/hooks/commit-msg.sample": "579a3c1e12a1e74a98169175fb913012",
".git/hooks/fsmonitor-watchman.sample": "a0b2633a2c8e97501610bd3f73da66fc",
".git/hooks/post-update.sample": "2b7ea5cee3c49ff53d41e00785eb974c",
".git/hooks/pre-applypatch.sample": "054f9ffb8bfe04a599751cc757226dda",
".git/hooks/pre-commit.sample": "5029bfab85b1c39281aa9697379ea444",
".git/hooks/pre-merge-commit.sample": "39cb268e2a85d436b9eb6f47614c3cbc",
".git/hooks/pre-push.sample": "2c642152299a94e05ea26eae11993b13",
".git/hooks/pre-rebase.sample": "56e45f2bcbc8226d2b4200f7c46371bf",
".git/hooks/pre-receive.sample": "2ad18ec82c20af7b5926ed9cea6aeedd",
".git/hooks/prepare-commit-msg.sample": "2b5c047bdb474555e1787db32b2d2fc5",
".git/hooks/push-to-checkout.sample": "c7ab00c7784efeadad3ae9b228d4b4db",
".git/hooks/sendemail-validate.sample": "4d67df3a8d5c98cb8565c07e42be0b04",
".git/hooks/update.sample": "647ae13c682f7827c22f5fc08a03674e",
".git/index": "e36830e75e86b36ec80a8ae470eed08f",
".git/info/exclude": "036208b4a1ab4a235d75c181e685e5a3",
".git/logs/HEAD": "25f596f8af767f786b2be7b7a6add4c6",
".git/logs/refs/heads/main": "dad5e967281b5c80aa82d7649e43e8e1",
".git/logs/refs/remotes/origin/main": "337a6de21a02b9c39c770cfe0c84f64d",
".git/objects/00/bc5be0ba7d46d1cb0e6554167d06898d9a9e49": "b15295f5f85ae5fbb492a65587d20f08",
".git/objects/06/ea9d4e12ef3c67b4c7d7944b27e73b21fc673e": "e99d6927a82630a34008ac425d5e6102",
".git/objects/07/d0ee7150c5458272b81c25fb2f44914c13e99c": "2c5a6100b4a6826da2d505312e586f7c",
".git/objects/08/11d110a5f5e259092e5cbf1e7c5127e1f34f22": "cc340ac681b80d1c2f572b3df432934e",
".git/objects/09/e78f46b0d8e74986c8811d530f6413f37d7f06": "db980523436ec327a61b7af9b778a231",
".git/objects/0e/8b05e523ed6a05cd1192425f69607082627fc9": "713977deed0567d0d9a5dd2fa21dcf81",
".git/objects/0f/29ccef665f4907b66b4c61e7bf7da2a9271ff2": "b39f995d987ec59555b6e0f435e49e8f",
".git/objects/1b/41eb1143d73f626cb3aef0b702a366a15d1df5": "5e73f20dfc1c93cf04a34ea298a195f7",
".git/objects/1f/08b161eddfc5f3085bc33437b5764b31b61f2e": "9cab3b21f7a9c80f3638f4077d6f5a6d",
".git/objects/21/d630e62a0456a8835447f1716c997d1097e32f": "99c9b51def5c08786a420002446dc29e",
".git/objects/2a/a9e34f8f3defde747f94a1956e676b6400f5e4": "2db867c75e67d267b4905bce5b1b31ad",
".git/objects/2e/86fbbd066c90e9801228533bd8f313b5cdd5ee": "92938915a41d314b1eedbb04f9a5f36f",
".git/objects/34/27be90c6eeb9df43357df25fd399639f75a51e": "6e5d1e65bade61e78dd9c3e479671eb1",
".git/objects/46/4ab5882a2234c39b1a4dbad5feba0954478155": "2e52a767dc04391de7b4d0beb32e7fc4",
".git/objects/47/d060cef2d8ab9fb1da9fbbcd9421d980d002ce": "d481147b71307b8a0f6f261aaf0b3495",
".git/objects/4e/e433437d8bbb3170c4ca1cd3b75768a031d4f2": "e87e6abd1dfa12626ae91254a0012629",
".git/objects/54/8d1f5db71a877e28abd67b880d048d77bf90f2": "16df6c972ef5f227ba1eb3832094dedc",
".git/objects/57/7946daf6467a3f0a883583abfb8f1e57c86b54": "846aff8094feabe0db132052fd10f62a",
".git/objects/5b/e4c2a95dd96329925907160bd19fde0ddac532": "c83dcdba811e902e6f3c7cfced618273",
".git/objects/5d/90926fceb1b1c97292181c56ec9e1ad2646d12": "d90c57ad31606096c6ad77ed52443a44",
".git/objects/6b/9862a1351012dc0f337c9ee5067ed3dbfbb439": "85896cd5fba127825eb58df13dfac82b",
".git/objects/75/1ddfc12ecb59e1f9810fddca1c8201fe307fa0": "fc79270ffdc4207505885eb4e4ad162f",
".git/objects/7a/ab8c0ebcc440fd4c37c0c0f07adcd8d30ef9e6": "1d3abb19ed9394bf89a8c4ca20a7875f",
".git/objects/7c/e29840ac730c741c4f1a03027d3259acb8d97f": "7527908fa0570f115c7ec1aa62d5b3bf",
".git/objects/80/6f37af9958f563653c1bc94535394e0fd0b8e8": "94777cc4ee3d68061d39204fc3173250",
".git/objects/82/dbb5aa3a82755c8805549615ca9d6955ef0c3b": "ac18c7287cf5071072e238b88a206bd7",
".git/objects/85/380ee71540444c46ff778386cdef898b240ab2": "708a3356963425494dfb0ac620760ba8",
".git/objects/88/cfd48dff1169879ba46840804b412fe02fefd6": "e42aaae6a4cbfbc9f6326f1fa9e3380c",
".git/objects/8a/51a9b155d31c44b148d7e287fc2872e0cafd42": "9f785032380d7569e69b3d17172f64e8",
".git/objects/8a/6aea3ec69444b76f6769193b70d5b16c6c2bb7": "facf1ba405e7de16f3fcdbc09a51a6b4",
".git/objects/8a/aa46ac1ae21512746f852a42ba87e4165dfdd1": "1d8820d345e38b30de033aa4b5a23e7b",
".git/objects/8c/754cff7e9f016f0219284be772484dc0b8dc0b": "2d86d1fd427c27081ea5305f2ef324d4",
".git/objects/93/b71e11deb0e6295a067ac46831ea6ce2676c0b": "ca74f8d4f5a2cf3a0f774d19fbfaf89c",
".git/objects/99/e20ef7f4b148a5f98eddcd1f5217d28b7d8cc0": "30a740ec9978200f01b6c8a319f3fbd4",
".git/objects/a8/8c9340e408fca6e68e2d6cd8363dccc2bd8642": "11e9d76ebfeb0c92c8dff256819c0796",
".git/objects/b1/c7ef35f5148f2db44b08982bffd67c03de10cb": "656176254d9a2a771612273af74e39e5",
".git/objects/b5/28983b1a237b4a09a7b14341b5f8bd4d561302": "e4a497d389fe79ca79a4b8fa1ae342b1",
".git/objects/b7/49bfef07473333cf1dd31e9eed89862a5d52aa": "36b4020dca303986cad10924774fb5dc",
".git/objects/b9/2a0d854da9a8f73216c4a0ef07a0f0a44e4373": "f62d1eb7f51165e2a6d2ef1921f976f3",
".git/objects/c3/0e46b23ba2a5c94e95b2f6651f32aa58c1c12c": "a2574cff8faf8c6220a039379966afd1",
".git/objects/cb/3cd3eb7f7e8e58416f56fc306a30d172bafd2f": "a6d602e27f431f6e6c6dd89103956cb7",
".git/objects/d1/71d6e6b9c2e5186acb9f9717436bd0ce521412": "397e8c21f1e406632888fdcb553b2818",
".git/objects/d4/3532a2348cc9c26053ddb5802f0e5d4b8abc05": "3dad9b209346b1723bb2cc68e7e42a44",
".git/objects/d6/9c56691fbdb0b7efa65097c7cc1edac12a6d3e": "868ce37a3a78b0606713733248a2f579",
".git/objects/d7/7cfefdbe249b8bf90ce8244ed8fc1732fe8f73": "9c0876641083076714600718b0dab097",
".git/objects/df/8a7b0d0b05a6f1b70438de8b3377d80964efb4": "6a36ca916c889fe223b3bbac5bbfa2a6",
".git/objects/e1/0a969228b5f7ab965da7dea4f6ca0c2d2a233a": "4e79d5382cc104a13f33c85c3f8baf2e",
".git/objects/e9/94225c71c957162e2dcc06abe8295e482f93a2": "2eed33506ed70a5848a0b06f5b754f2c",
".git/objects/e9/a8e8ae1b4404efbe000a1008fce403f90c0c44": "52380831da6f2a773981bb9b711affd5",
".git/objects/eb/9b4d76e525556d5d89141648c724331630325d": "37c0954235cbe27c4d93e74fe9a578ef",
".git/objects/f2/04823a42f2d890f945f70d88b8e2d921c6ae26": "6b47f314ffc35cf6a1ced3208ecc857d",
".git/objects/f5/72b90ef57ee79b82dd846c6871359a7cb10404": "e68f5265f0bb82d792ff536dcb99d803",
".git/objects/ff/523456f8884b56dcf2ddb7381be529c94f0c83": "a8269e79cdde51e23079f5e5c9253cce",
".git/objects/ff/90d8d13223cc425ec0db50f166523b3c186286": "18da566c563e8bb6057c038f242cef1f",
".git/refs/heads/main": "fa682840dd069a569d57d2db57434c5d",
".git/refs/remotes/origin/main": "fa682840dd069a569d57d2db57434c5d",
"assets/AssetManifest.bin": "dec07a788a91eac46b004f226ebcc8f5",
"assets/AssetManifest.bin.json": "1dbcb8ea27fcb81db041dfd2aa9fa2b2",
"assets/AssetManifest.json": "aed668ce266548b4e479e518f3ecff4e",
"assets/assets/adrianbabadingbading.jpg": "53fc8c39e06bb29b7aaa69511cd4b252",
"assets/assets/loopvid.mp4": "554ee10b052cd036ba2d01bb9f7c85db",
"assets/assets/markigop.jpg": "11762004df98a3314885b5738a38e40e",
"assets/assets/tepu.jpg": "446247264641351410eff709fdddc3de",
"assets/FontManifest.json": "dc3d03800ccca4601324923c0b1d6d57",
"assets/fonts/MaterialIcons-Regular.otf": "35ce74f93eb4274b5799e20c3fffdd74",
"assets/NOTICES": "6ebc0f9f0758dd36388d1a4ef48e3855",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "33b7d9392238c04c131b6ce224e13711",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"canvaskit/canvaskit.js": "8cf6e87eff144e2453a9640bfa1a4ad0",
"canvaskit/canvaskit.js.symbols": "9cd6c6f6517e7d232456285d2e0f4b9a",
"canvaskit/canvaskit.wasm": "a5ae4a0b6ab49a8cd2ecaaea9a99b41d",
"canvaskit/chromium/canvaskit.js": "9dc7a140b1f0755e6321e9c61b9bd4d9",
"canvaskit/chromium/canvaskit.js.symbols": "e878fd5eeae47b666d050659717fe4c4",
"canvaskit/chromium/canvaskit.wasm": "efcf298250fd42f5e92783783a580476",
"canvaskit/skwasm.js": "f2ad9363618c5f62e813740099a80e63",
"canvaskit/skwasm.js.symbols": "3a68e6227874dc620b3d35fdccf1aa77",
"canvaskit/skwasm.wasm": "4b92197bab99c18b9edc6bf64a6dc0e6",
"canvaskit/skwasm_st.js": "d1326ceef381ad382ab492ba5d96f04d",
"canvaskit/skwasm_st.js.symbols": "0433a19df15722775200727248c3295e",
"canvaskit/skwasm_st.wasm": "b2953209b604653bd60218023cba4fbf",
"favicon.png": "5dcef449791fa27946b3d35ad8803796",
"flutter.js": "76f08d47ff9f5715220992f993002504",
"flutter_bootstrap.js": "06b7e751d2fde3fdbd0f1b1898d60e3a",
"icons/Icon-192.png": "ac9a721a12bbc803b44f645561ecb1e1",
"icons/Icon-512.png": "96e752610906ba2a93c65f8abe1645f1",
"icons/Icon-maskable-192.png": "c457ef57daa1d16f64b27b786ec2ea3c",
"icons/Icon-maskable-512.png": "301a7604d45b3e739efc881eb04896ea",
"index.html": "60098e70cd48a8900c671ba8ec04608f",
"/": "60098e70cd48a8900c671ba8ec04608f",
"main.dart.js": "3733ac220d6c97a443f95bb1aca17540",
"manifest.json": "25c9b1fd778aad73352735b3b6194c7e",
"version.json": "535ed88b19066c48e740b6825c34dbf7"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
