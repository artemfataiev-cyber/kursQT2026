#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "routemanager.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    QQmlApplicationEngine engine;

    RouteManager routeManager;
    qmlRegisterSingletonInstance("kurs", 1, 0, "RouteBackend", &routeManager);
    engine.rootContext()->setContextProperty("routeBackend", &routeManager);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    engine.loadFromModule("kurs", "Main");

    return QCoreApplication::exec();
}