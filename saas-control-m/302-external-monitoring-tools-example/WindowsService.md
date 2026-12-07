## Configuring the Alerts Listener as a Windows Service

This procedure describes how to configure an alerts_listener system service on a Windows operating system.
You can use this service instead of the Automation API commands to start or stop alerts listening.

### Before You Begin

Ensure successful completion of the following steps described in [Setting Up External Alerts](https://documents.bmc.com/supportu/dev-saas/en-US/Documentation/Alerts.htm#Setting).
1. Enable external alerts.
2. (Optional) Submit a template to configure alert details.
3. Set the Saas Control-M environment.
4. Submit a script with details of external alert handling


### Begin
Use a wrapper executable such as [WinSW](https://github.com/winsw/winsw)
(Windows Service Wrapper), Or [NSSM](https://nssm.cc/scenarios)
(Non-Sucking Service Manager) to register the ctm.cmd executable of 
[Control-M Automation API CLI](https://docs.bmc.com/docs/saas-api/setting-up-the-api-946711372.html#SettinguptheAPI-ctm_cliInstallingtheControl-MAutomationAPICLI)
as a system service named alerts_listener, as follows:

- #### WinSW

Create a configuration file with the details of the service, as in the following example:
```xml
<service>
	<id>alerts_listener</id>
	<name>Control-M Alerts Listener</name>
	<description>This service runs Control-M Alerts Listener</description>
	<executable>@{CTM_CLI_PATH}\ctm.cmd</executable>
	<startarguments>run alerts:listener::start</startarguments>
	<stopexecutable>@{CTM_CLI_PATH}\ctm.cmd</stopexecutable>
	<stoparguments>run alerts:listener::stop</stoparguments>
	<startmode>Manual</startmode>
	<onfailure action="restart"/>
	<log mode="roll"/>
	<logpath>%CTM_CLI_PROFILE_PATH%\logs</logpath>
</service>
```
Submit your configuration file when you install the service by running the following command:
**alerts_listener install**

##### Running the Service with a Supervisor Script

If the service starts successfully but then always moves to **Stopped**, you can run the service through the
[alerts_listener_service.ps1](alerts_listener_service.ps1) PowerShell script instead of running **ctm.cmd** directly.
The script stays running, checks every 30 seconds that the alerts listener process is alive, and starts it again if it is not.
When the service stops, the script runs again with the **-Stop** switch, creates a stop-flag file so the listener is not started again, and stops the listener.

Download the script and set **$ctm** in it to the full path of your **ctm.cmd** file.
The script creates the stop-flag file in its own folder, so the service account must have write permission to that folder.

Then point the WinSW configuration file to the script, as in the following example:
```xml
<service>
  <id>alerts_listener</id>
  <name>Control-M Alerts Listener</name>
  <description>This service runs and supervises the Control-M Alerts Listener</description>
  <executable>powershell.exe</executable>
  <startarguments>-NoProfile -ExecutionPolicy Bypass -File "C:\path\to\alerts_listener_service.ps1"</startarguments>
  <stopexecutable>powershell.exe</stopexecutable>
  <stoparguments>-NoProfile -ExecutionPolicy Bypass -File "C:\path\to\alerts_listener_service.ps1" -Stop</stoparguments>
  <stoptimeout>60 sec</stoptimeout>
  <startmode>Automatic</startmode>
  <onfailure action="restart" delay="30 sec"/>
  <log mode="roll"/>
  <logpath>C:\path\to\logs</logpath>
</service>
```
- **stoptimeout** is 60 seconds, so the script has time to notice the stop-flag file during its 30-second wait.
- **startmode** is **Automatic**, so the service also starts after a reboot.
- The script output, including the output of each start attempt, is written to the WinSW **out.log** file in the **logpath** folder.

##### Running the Service as a Specific User

By default, the service runs as the LocalSystem account.
The Automation API CLI reads its configuration (environments, tokens and alerts listener settings) from the profile of the user who runs it, so under LocalSystem the alerts listener does not find the configuration you set up.
Run the service as the same Windows user that set up the Control-M environment and the alerts listener, by adding a **serviceaccount** element to the WinSW configuration file:
```xml
<serviceaccount>
  <domain>YOUR_DOMAIN</domain>
  <user>your_user</user>
  <password>your_password</password>
  <allowservicelogon>true</allowservicelogon>
</serviceaccount>
```
- **domain** is required for a domain user. For a local user account, you can leave it out, and it defaults to the local computer.
- **allowservicelogon** grants the user the **Log on as a service** right. A missing right, or a wrong password, makes the service fail to start with the error **Cannot start service 'alerts_listener' on computer '.'**. The exact reason appears in Event Viewer, under **Windows Logs** > **System**.
- The password is stored in plain text in the configuration file.

After any change to the configuration file, reinstall the service by running **alerts_listener uninstall** and then **alerts_listener install**.

- #### NSSM

Install the **alerts_listener** service using the following command

**nssm install alerts_listener**

In the NSSM Service Installer, define the path to the **ctm.cmd** executable in the **Application** tab and the credentials of your Control-M user account in the **Log on** tab.
From a command line, run the **alerts_listener** service with one of the following commands:
- ***start***
- ***stop***

