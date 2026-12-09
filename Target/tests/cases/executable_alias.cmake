rcmAddExecutable(app ALIAS App::main SOURCES "${SRC}/main.c")

assertProperty(app TYPE EXECUTABLE)
assertAlias(App::main app)