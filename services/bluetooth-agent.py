#!/usr/bin/env python3
"""Passes Bluetooth pairing questions to the shell, and its answers back.

BlueZ, the Bluetooth service, asks a program called an "agent" when a device
needs a code. Quickshell can't be one, so BluetoothAgent.qml runs this script.

Each question is a line of JSON on the output. Each answer is a line on the
input: "yes", "no", or a code.
"""

import json
import os

from gi.repository import Gio, GLib

PATH = "/miseshell/agent"
INTERFACE = Gio.DBusNodeInfo.new_for_xml("""
<node>
  <interface name="org.bluez.Agent1">
    <method name="Release"/>
    <method name="Cancel"/>
    <method name="RequestPinCode"><arg type="o"/><arg type="s" direction="out"/></method>
    <method name="RequestPasskey"><arg type="o"/><arg type="u" direction="out"/></method>
    <method name="DisplayPinCode"><arg type="o"/><arg type="s"/></method>
    <method name="DisplayPasskey"><arg type="o"/><arg type="u"/><arg type="q"/></method>
    <method name="RequestConfirmation"><arg type="o"/><arg type="u"/></method>
    <method name="RequestAuthorization"><arg type="o"/></method>
    <method name="AuthorizeService"><arg type="o"/><arg type="s"/></method>
  </interface>
</node>
""").interfaces[0]

waiting = None  # the question that has no answer yet
loop = GLib.MainLoop()
bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)


def send(kind, device="", code=""):
    # ".../dev_AA_BB_CC_DD_EE_FF" ends with the address.
    address = device.rpartition("dev_")[2].replace("_", ":")
    print(json.dumps({"type": kind, "address": address, "code": code}), flush=True)


def reject(question):
    question.return_dbus_error("org.bluez.Error.Rejected", "Rejected")


def on_question(_bus, _sender, _path, _interface, method, args, question):
    global waiting
    args = args.unpack()

    # These only show something, so BlueZ doesn't wait for an answer.
    if method == "DisplayPinCode":
        send("show", *args)
        question.return_value(None)
    elif method == "DisplayPasskey":
        send("show", args[0], f"{args[1]:06}")
        question.return_value(None)
    elif method in ("Cancel", "Release"):
        waiting = None
        send("cancel")
        question.return_value(None)
    elif method == "AuthorizeService":
        # A paired device without auto-connect that tries to connect by itself.
        reject(question)
    else:
        waiting = question

        if method == "RequestConfirmation":
            send("confirm", args[0], f"{args[1]:06}")
        elif method == "RequestAuthorization":
            send("accept", args[0])
        else:
            send("pin" if method == "RequestPinCode" else "passkey", args[0])


def on_answer(answer):
    global waiting

    if waiting is None:
        return

    question, waiting = waiting, None
    method = question.get_method_name()

    if answer == "no":
        reject(question)
    elif method == "RequestPinCode":
        question.return_value(GLib.Variant("(s)", (answer,)))
    elif method == "RequestPasskey":
        question.return_value(GLib.Variant("(u)", (int(answer),)))
    else:
        question.return_value(None)


def on_input(file, _condition):
    data = os.read(file, 1024).decode()

    if not data:  # the shell is gone
        loop.quit()
        return False

    for line in data.splitlines():
        on_answer(line)

    return True


def register(*_):
    def call(method, args):
        bus.call_sync("org.bluez", "/org/bluez", "org.bluez.AgentManager1", method, args, None, 0, -1)

    # "KeyboardDisplay" means that we can both show and enter a code.
    call("RegisterAgent", GLib.Variant("(os)", (PATH, "KeyboardDisplay")))
    call("RequestDefaultAgent", GLib.Variant("(o)", (PATH,)))


bus.register_object(PATH, INTERFACE, on_question)
# Runs now, and again whenever the Bluetooth service restarts.
Gio.bus_watch_name_on_connection(bus, "org.bluez", 0, register, None)
GLib.io_add_watch(0, 0, GLib.IOCondition.IN | GLib.IOCondition.HUP, on_input)
loop.run()
