add_library(app INTERFACE)
add_library(app_alias ALIAS app)
rcmGenerateBuildInfo(TARGETS app_alias)