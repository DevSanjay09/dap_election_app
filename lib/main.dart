import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

void main() {
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const DapApp());
}

class DapApp extends StatelessWidget {
  const DapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DAP Election App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A), // Deep Blue
          primary: const Color(0xFF1E3A8A),
          secondary: const Color(0xFF0EA5E9), // Light Blue
          surface: Colors.grey.shade50,
        ),
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        scaffoldBackgroundColor: Colors.grey.shade50,
      ),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _controller = Completer<GoogleMapController>();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final LatLng dindigul = const LatLng(10.3673, 77.9803);
  Set<Marker> markers = {};
  String? selectedPlaceName;
  LatLng? selectedLocation;
  bool _isLoadingLocation = false;

  final Map<String, LatLng> places = {
    "Athoor": const LatLng(10.35, 77.92),
    "Batlagundu": const LatLng(10.16, 77.76),
    "Dindigul": const LatLng(10.3673, 77.9803),
    "Guziliamparai": const LatLng(10.57, 77.85),
    "Kodaikanal": const LatLng(10.23, 77.49),
    "Municipal Corporations": const LatLng(10.36, 77.98),
    "Municipality": const LatLng(10.36, 77.97),
    "Natham": const LatLng(10.22, 78.23),
    "Nilakottai": const LatLng(10.16, 77.85),
    "Oddanchatram": const LatLng(10.48, 77.75),
    "Palani": const LatLng(10.45, 77.52),
    "Reddiarchatram": const LatLng(10.33, 77.93),
    "Shanarpatty": const LatLng(10.44, 78.02),
    "Thoppampatty": const LatLng(10.34, 77.47),
    "Town Panchayat": const LatLng(10.36, 77.96),
    "Vadamadurai": const LatLng(10.44, 77.62),
    "Vedasandur": const LatLng(10.53, 77.95),
  };

  // A sleek, minimal map style hiding distracting POIs
  final String _mapStyle = '''
  [
    {
      "featureType": "poi.business",
      "stylers": [
        { "visibility": "off" }
      ]
    },
    {
      "featureType": "poi.park",
      "elementType": "labels.text.fill",
      "stylers": [
        { "color": "#447530" }
      ]
    },
    {
      "featureType": "poi.park",
      "elementType": "geometry.fill",
      "stylers": [
        { "color": "#e5f0dc" }
      ]
    },
    {
      "featureType": "transit.station",
      "stylers": [
        { "visibility": "off" }
      ]
    },
    {
      "featureType": "water",
      "elementType": "geometry",
      "stylers": [
        { "color": "#c4dff6" }
      ]
    }
  ]
  ''';

  @override
  void initState() {
    super.initState();
    _initMarkers();
    _handleLocationPermission();
  }

  Future<void> _handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return;
    } 
  }

  void _initMarkers() {
    setState(() {
      markers = places.entries.map((entry) {
        return Marker(
          markerId: MarkerId(entry.key),
          position: entry.value,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          onTap: () {
            _updateSelectedLocation(entry.key, entry.value);
          },
        );
      }).toSet();
    });
  }
  
  void _updateSelectedLocation(String name, LatLng location) {
    setState(() {
      selectedPlaceName = name;
      selectedLocation = location;
    });
    _zoomToLocation(location, zoom: 14.5, tilt: 45);
  }

  Future<void> _zoomToLocation(LatLng location, {double zoom = 12, double tilt = 0}) async {
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: location,
          zoom: zoom,
          tilt: tilt,
        ),
      ),
    );
  }

  void _selectPlaceFromDrawer(String place) {
    Navigator.pop(context); // Close drawer smoothly
    if (places.containsKey(place)) {
      _updateSelectedLocation(place, places[place]!);
    } else {
      // It's a custom location from geocoding search
      // Assuming coordinates were fetched and will be set separately if needed
    }
  }
  
  Future<void> _geolocateUser() async {
    setState(() {
      _isLoadingLocation = true;
      selectedPlaceName = null;
      selectedLocation = null;
    });
    
    try {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      LatLng userLocation = LatLng(position.latitude, position.longitude);
      
      setState(() {
        selectedPlaceName = "My Location";
        selectedLocation = userLocation;
        // Optionally add a temporary marker for the user if they want to tap it
        markers.add(
          Marker(
            markerId: const MarkerId("my_location_marker"),
            position: userLocation,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            infoWindow: const InfoWindow(title: "You are here"),
          )
        );
      });
      
      _zoomToLocation(userLocation, zoom: 15.5, tilt: 30);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not get current location. Please verify permissions.')),
      );
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      extendBodyBehindAppBar: true,
      drawer: _buildPremiumDrawer(),
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: (GoogleMapController controller) {
              controller.setMapStyle(_mapStyle);
              _controller.complete(controller);
            },
            initialCameraPosition: CameraPosition(
              target: dindigul,
              zoom: 11,
            ),
            markers: markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            onTap: (_) {
              setState(() {
                selectedPlaceName = null;
                selectedLocation = null;
                // remove dynamic markers if any
                markers.removeWhere((m) => m.markerId.value == "search_result" || m.markerId.value == "my_location_marker");
              });
              _zoomToLocation(dindigul, zoom: 11, tilt: 0);
            },
          ),
          
          // Floating Search/Menu Bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: SafeArea(child: _buildFloatingSearchBar()),
          ),

          // Custom Floating Bottom Card for Selected Location
          AnimatedPositioned(
            duration: const Duration(milliseconds: 350),
            curve: Curves.fastOutSlowIn,
            bottom: selectedPlaceName != null ? 32 : -200, 
            left: 16,
            right: 16,
            child: _buildLocationDetailsCard(),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: selectedPlaceName != null ? 140 : 0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _buildCustomFAB(
              icon: Icons.add,
              onPressed: () async {
                final controller = await _controller.future;
                controller.animateCamera(CameraUpdate.zoomIn());
              },
            ),
            const SizedBox(height: 12),
            _buildCustomFAB(
              icon: Icons.remove,
              onPressed: () async {
                final controller = await _controller.future;
                controller.animateCamera(CameraUpdate.zoomOut());
              },
            ),
            const SizedBox(height: 16),
            FloatingActionButton(
              heroTag: 'myLocation',
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onPressed: _isLoadingLocation ? null : _geolocateUser,
              child: _isLoadingLocation 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.my_location),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomFAB({required IconData icon, required VoidCallback onPressed}) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Center(
            child: Icon(icon, color: Colors.black87),
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumDrawer() {
    return Drawer(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 32, 
              bottom: 32, 
              left: 24, 
              right: 24,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF0EA5E9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.map_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  "Dindigul District",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "DAP Election Overview",
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: places.keys.length,
              itemBuilder: (context, index) {
                String place = places.keys.elementAt(index);
                bool isSelected = selectedPlaceName == place;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    tileColor: isSelected 
                        ? Theme.of(context).colorScheme.primary.withOpacity(0.08) 
                        : Colors.transparent,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? Theme.of(context).colorScheme.primary.withOpacity(0.15)
                            : Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 20,
                        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.shade500,
                      ),
                    ),
                    title: Text(
                      place,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.black87,
                      ),
                    ),
                    trailing: isSelected 
                        ? Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.primary) 
                        : null,
                    onTap: () => _selectPlaceFromDrawer(place),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.black87),
              onPressed: () {
                _scaffoldKey.currentState?.openDrawer();
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  final result = await showSearch(
                    context: context,
                    delegate: _PlaceSearchDelegate(places.keys.toList()),
                  );
                  if (result is Map<String, dynamic>) {
                    final latLng = result['location'] as LatLng;
                    final name = result['name'] as String;
                    
                    setState(() {
                      markers.removeWhere((m) => m.markerId.value == "search_result");
                      markers.add(
                        Marker(
                          markerId: const MarkerId("search_result"),
                          position: latLng,
                          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange), // Distinct color
                        )
                      );
                    });
                    _updateSelectedLocation(name, latLng);
                  } else if (result is String && result.isNotEmpty) {
                    _selectPlaceFromDrawer(result);
                  }
                },
                child: Container(
                  color: Colors.transparent, // Ensures the whole area is tappable
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    selectedPlaceName ?? "Search locations...",
                    style: GoogleFonts.poppins(
                      color: selectedPlaceName != null ? Colors.black87 : Colors.grey.shade500,
                      fontSize: 13,
                      fontWeight: selectedPlaceName != null ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
            if (selectedPlaceName != null)
              IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.black54),
                onPressed: () {
                  setState(() {
                    selectedPlaceName = null;
                    selectedLocation = null;
                    markers.removeWhere((m) => m.markerId.value == "search_result" || m.markerId.value == "my_location_marker");
                  });
                  _zoomToLocation(dindigul, zoom: 11, tilt: 0);
                },
              )
            else
              IconButton(
                icon: const Icon(Icons.search_rounded, color: Colors.grey),
                onPressed: () async {
                  final result = await showSearch(
                    context: context,
                    delegate: _PlaceSearchDelegate(places.keys.toList()),
                  );
                  if (result is Map<String, dynamic>) {
                    final latLng = result['location'] as LatLng;
                    final name = result['name'] as String;
                    
                    setState(() {
                      markers.removeWhere((m) => m.markerId.value == "search_result");
                      markers.add(
                        Marker(
                          markerId: const MarkerId("search_result"),
                          position: latLng,
                          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
                        )
                      );
                    });
                    _updateSelectedLocation(name, latLng);
                  } else if (result is String && result.isNotEmpty) {
                    _selectPlaceFromDrawer(result);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationDetailsCard() {
    if (selectedPlaceName == null || selectedLocation == null) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 30,
            offset: const Offset(0, 15),
            spreadRadius: 5,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF0EA5E9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0EA5E9).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: const Icon(
                  Icons.location_city_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedPlaceName!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.near_me_rounded, size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          "Lat: ${selectedLocation!.latitude.toStringAsFixed(3)}, Lng: ${selectedLocation!.longitude.toStringAsFixed(3)}",
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                _zoomToLocation(selectedLocation!, zoom: 16.5, tilt: 60);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                shadowColor: Theme.of(context).colorScheme.primary.withOpacity(0.5),
              ),
              icon: const Icon(Icons.explore_rounded),
              label: Text(
                "Explore Area",
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}

class _PlaceSearchDelegate extends SearchDelegate<dynamic> {
  final List<String> predefinedPlaces;

  _PlaceSearchDelegate(this.predefinedPlaces);
  
  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        iconTheme: theme.iconTheme.copyWith(color: Colors.black87),
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade500),
      ),
      textTheme: theme.textTheme.copyWith(
        titleLarge: GoogleFonts.poppins(fontSize: 13, color: Colors.black87),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Colors.black87,
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear, color: Colors.black54),
          onPressed: () {
            query = '';
          },
        )
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back, color: Colors.black87),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    if (query.trim().isEmpty) return buildSuggestions(context);
    
    return FutureBuilder<List<Location>>(
      future: locationFromAddress(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Text(
              "No results found for '$query'",
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.black54),
            ),
          );
        }
        
        final loc = snapshot.data!.first;
        final latLng = LatLng(loc.latitude, loc.longitude);
        
        return ListView(
          children: [
            ListTile(
              leading: Icon(Icons.map_rounded, color: Theme.of(context).colorScheme.primary),
              title: Text(
                query,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600
                ),
              ),
              subtitle: Text("Global Search Result"),
              onTap: () {
                close(context, {
                  'name': query,
                  'location': latLng,
                });
              },
            )
          ],
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = predefinedPlaces
        .where((place) => place.toLowerCase().contains(query.toLowerCase()))
        .toList();

    return Container(
      color: Colors.grey.shade50,
      child: Column(
        children: [
          if (query.isNotEmpty)
            ListTile(
              leading: Icon(Icons.search, color: Theme.of(context).colorScheme.secondary),
              title: Text(
                "Search globally for '$query'",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
              onTap: () {
                showResults(context);
              },
            ),
          Expanded(
            child: ListView.builder(
              itemCount: suggestions.length,
              itemBuilder: (context, index) {
                final place = suggestions[index];
                return ListTile(
                  leading: Icon(Icons.location_on_rounded, color: Theme.of(context).colorScheme.primary),
                  title: Text(
                    place,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  onTap: () {
                    close(context, place);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}