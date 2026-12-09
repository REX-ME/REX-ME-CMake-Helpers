rcmConfigureObject(objlib SOURCES "${SRC}/lib.c" INCLUDE "${SRC}")
rcmAddTest(object_link SOURCES "${SRC}/test_answer.c" LINK objlib)