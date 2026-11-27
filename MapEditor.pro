#-------------------------------------------------
#
# Project created by QtCreator 2019-02-25T08:26:33
#
#-------------------------------------------------

QT       += core gui
CONFIG += c++2a

greaterThan(QT_MAJOR_VERSION, 4): QT += widgets
lessThan(QT_MAJOR_VERSION, 5):	  QT += opengl
greaterThan(QT_MAJOR_VERSION, 5): QT += opengl openglwidgets

TARGET = MapEditor
TEMPLATE = app

# The following define makes your compiler emit warnings if you use
# any feature of Qt which has been marked as deprecated (the exact warnings
# depend on your compiler). Please consult the documentation of the
# deprecated API in order to know how to port your code away from it.
DEFINES += QT_DEPRECATED_WARNINGS

# You can also make your code fail to compile if you use deprecated APIs.
# In order to do so, uncomment the following line.
# You can also select to disable deprecated APIs only up to a certain version of Qt.
#DEFINES += QT_DISABLE_DEPRECATED_BEFORE=0x060000    # disables all the APIs deprecated before Qt 6.0.0

# Dependencies are siblings in the Kreatures-Engine superproject.
KREATURES_ROOT = $$clean_path($$PWD/../..)
SPEHLEON_ROOT = $$KREATURES_ROOT/Spehleon
THIRDPARTY_ROOT = $$KREATURES_ROOT/ThirdParty

INCLUDEPATH += \
	$$KREATURES_ROOT \
	$$SPEHLEON_ROOT \
	$$SPEHLEON_ROOT/lib \
	$$THIRDPARTY_ROOT \
	$$THIRDPARTY_ROOT/loguru

LIBS += -lGLEW -lGL -lGLU -ldrm -lz \
	-L$$THIRDPARTY_ROOT/lz4/build/cmake -llz4

DEFINES += GLM_EXT_INCLUDED GLM_FORCE_INLINE GLM_ENABLE_EXPERIMENTAL

SOURCES += \
	$$SPEHLEON_ROOT/lib/Support/compressedshadersource.cpp \
	$$SPEHLEON_ROOT/lib/Threads/lf_thread.cpp \
	$$SPEHLEON_ROOT/lib/Threads/log_files.cpp \
	$$SPEHLEON_ROOT/lib/Threads/threaddata.cpp \
	$$SPEHLEON_ROOT/lib/qt-gl/initialize_gl.cpp \
	$$SPEHLEON_ROOT/lib/qt-gl/gl_viewwidget.cpp \
	$$SPEHLEON_ROOT/lib/qt-gl/viewparentinterface.cpp \
	$$THIRDPARTY_ROOT/loguru/loguru.cpp \
	colorprogressindicator.cpp \
	exportoptions.cpp \
        main.cpp \
        mainwindow.cpp \
	src/Shaders/arrowshader.cpp \
	src/Shaders/computehistogram.cpp \
    src/Shaders/mouseshader.cpp \
	src/Shaders/shaders.cpp \
	src/Shaders/simpleshaderbase.cpp \
	src/color_rooms.cpp \
    src/document.cpp \
    src/commandlist.cpp \
	src/edgerange.cpp \
	src/entitysystem.cpp \
	src/glm_iostream.cpp \
    src/glviewwidget.cpp \
    src/backgroundimage.cpp \
    src/Shaders/transparencyshader.cpp \
    src/Shaders/defaulttextures.cpp \
    src/Shaders/defaultvaos.cpp \
    src/Shaders/blitshader.cpp \
	src/histogram.cpp \
	src/histogramwidget.cpp \
    src/metaroom.cpp \
    src/lf_math.cpp \
	src/metaroom_gl.cpp \
	src/metaroom_memory.cpp \
    src/metaroomselection.cpp \
	src/mvsf_sampler.cpp \
    src/quadtree.cpp \
    src/controllerfsm.cpp \
    src/Shaders/uniformcolorshader.cpp \
    src/indexbuffers.cpp \
    src/Shaders/selectedroomshader.cpp \
    src/Shaders/roomoutlineshader.cpp \
    src/Shaders/doorshader.cpp \
    src/clipboard.cpp \
	src/reseatalgorithm.cpp \
	src/roomrange.cpp \
	src/sort_unique.cpp \
	src/walltype_db.cpp \
	src/widget_rangeslider.cpp

HEADERS += \
	$$SPEHLEON_ROOT/lib/qt-gl/gl_viewwidget.h \
	$$SPEHLEON_ROOT/lib/Support/counted_ptr.hpp \
	$$SPEHLEON_ROOT/lib/Support/shared_array.hpp \
	$$SPEHLEON_ROOT/lib/Support/lockfreequeue.hpp \
	$$SPEHLEON_ROOT/lib/Support/numeric_range.hpp \
	$$SPEHLEON_ROOT/lib/Support/unsafe_view.hpp \
	$$SPEHLEON_ROOT/lib/Support/compressedshadersource.h \
	$$SPEHLEON_ROOT/lib/qt-gl/initialize_gl.h \
	$$SPEHLEON_ROOT/lib/qt-gl/viewparentinterface.h \
	colorprogressindicator.h \
	exportoptions.h \
        mainwindow.h \
	nlohmann/json_detail.hpp \
	src/Shaders/arrowshader.h \
	src/Shaders/computehistogram.h \
    src/Shaders/mouseshader.h \
	src/Shaders/shaders.h \
	src/Shaders/simpleshaderbase.h \
	src/color_rooms.h \
    src/document.h \
    src/commandlist.h \
	src/edgerange.h \
	src/entitysystem.h \
	src/enums.hpp \
	src/glm_iostream.h \
    src/glviewwidget.h \
    src/fmoderror.h \
    src/backgroundlayer.h \
    src/backgroundimage.h \
    src/byte_swap.h \
    src/Shaders/transparencyshader.h \
    src/Shaders/defaulttextures.h \
    src/Shaders/defaultvaos.h \
    src/Shaders/blitshader.h \
	src/histogram.h \
	src/histogramwidget.h \
    src/metaroom.h \
    src/lf_math.h \
	src/metaroom_gl.h \
	src/metaroom_memory.h \
    src/metaroomselection.h \
	src/mvsf_sampler.h \
    src/quadtree.h \
    src/controllerfsm.h \
    src/Shaders/uniformcolorshader.h \
    src/indexbuffers.h \
    src/Shaders/selectedroomshader.h \
    src/Shaders/roomoutlineshader.h \
    src/Shaders/doorshader.h \
    src/clipboard.h \
	src/reseatalgorithm.h \
	src/roomrange.h \
	src/sort_unique.h \
	src/walltype_db.h \
	src/widget_rangeslider.h

FORMS += \
        colorprogressindicator.ui \
        exportoptions.ui \
        mainwindow.ui

# Default rules for deployment.
#qnx: target.path = /tmp/$${TARGET}/bin
#else: unix:!android: target.path = /opt/$${TARGET}/bin
#!isEmpty(target.path): INSTALLS += target

RESOURCES += \
	resources.qrc

# Unit tests compile into the app and run via `MapEditor --gtest`, which
# exits without creating a window. Debug-only, like the Engine's ENGINE_TESTS.
CONFIG(debug, debug|release) {
	DEFINES += MAPEDITOR_TESTS
	DEFINES += MAPEDITOR_TEST_DATA=\\\"$$PWD/tests/data\\\"
	SOURCES += \
		tests/metaroom_gtest.cpp \
		tests/metaroom_file_gtest.cpp
	LIBS += -lgtest
}
