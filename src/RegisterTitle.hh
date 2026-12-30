#pragma once

#import <Cocoa/Cocoa.h>
#include <functional>
#include <string>
#include <unordered_map>

namespace Shattered4D {

    // Callback type: takes the window content frame and returns the NSView for that screen
    using ScreenFactory = std::function<NSView*(NSRect frame)>;

    // Callback type: notified by RegisterTitle when a valid screen switch occurs
    using ScreenChangeHandler = std::function<void(const std::string& screenName, NSView* view)>;

    class RegisterTitle {
    public:
        static RegisterTitle& instance() {
            static RegisterTitle registry;
            return registry;
        }

        // Register a screen name and its factory builder
        void registerScreen(const std::string& screenName, ScreenFactory factory) {
            _screens[screenName] = std::move(factory);
        }

        // Check if a screen name is registered
        bool isRegistered(const std::string& screenName) const {
            return _screens.find(screenName) != _screens.end();
        }

        // Set the listener in main.mm that swaps the active window contentView
        void setOnScreenChange(ScreenChangeHandler handler) {
            _onScreenChange = std::move(handler);
        }

        // Trigger a screen switch: only activates if screenName exists in the registry
        bool openScreen(const std::string& screenName, NSRect frame) {
            auto it = _screens.find(screenName);
            if (it == _screens.end()) {
                return false; // Screen not registered; ignore request
            }

            _activeScreen = screenName;
            NSView* newView = it->second(frame);

            if (_onScreenChange && newView != nil) {
                _onScreenChange(screenName, newView);
            }
            return true;
        }

        const std::string& activeScreen() const {
            return _activeScreen;
        }

    private:
        RegisterTitle() = default;
        std::unordered_map<std::string, ScreenFactory> _screens;
        ScreenChangeHandler _onScreenChange;
        std::string _activeScreen;
    };

} // namespace Shattered4D
