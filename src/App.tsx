import { useState, useEffect } from 'react'
import reactLogo from './assets/react.svg'
import viteLogo from '/vite.svg'
import './App.css'
import { Config, ConfigKey } from './config/Config'

function App() {
  const [count, setCount] = useState(0)
  const [config, setConfig] = useState<Config | null>(null)
  const [configError, setConfigError] = useState<string | null>(null)

  useEffect(() => {
    const loadConfig = async () => {
      try {
        const configInstance = Config.getInstance()
        await configInstance.load()
        setConfig(configInstance)
      } catch (error) {
        console.error('Failed to load config:', error)
        setConfigError(error instanceof Error ? error.message : 'Unknown error')
      }
    }
    loadConfig()
  }, [])

  return (
    <>
      <div>
        <a href="https://vite.dev" target="_blank">
          <img src={viteLogo} className="logo" alt="Vite logo" />
        </a>
        <a href="https://react.dev" target="_blank">
          <img src={reactLogo} className="logo react" alt="React logo" />
        </a>
      </div>
      <h1>Vite + React</h1>
      {configError && (
        <div className="config-error" style={{ color: 'red' }}>
          <p>Config Error: {configError}</p>
        </div>
      )}
      {config && config.isLoaded() && (
        <div className="config-info">
          <p>Config loaded: {config.getString(ConfigKey.APP_NAME)} v{config.getString(ConfigKey.VERSION)}</p>
          <p>Environment: {config.getString(ConfigKey.ENVIRONMENT)}</p>
          <p>Env Name: {config.getString(ConfigKey.ENV_NAME)}</p>
          <p>API URL: {config.getString(ConfigKey.API_URL)}</p>
          <p>Feature Flags: {config.getArray(ConfigKey.FEATURE_FLAGS).join(', ')}</p>
          <p>Max Retries: {config.getNumber(ConfigKey.MAX_RETRIES)}</p>
          <p>Logging Enabled: {config.getBoolean(ConfigKey.ENABLE_LOGGING) ? 'Yes' : 'No'}</p>
          <p>Allowed Origins: {config.getArray(ConfigKey.ALLOWED_ORIGINS).join(', ')}</p>
        </div>
      )}
      <div className="card">
        <button onClick={() => setCount((count) => count + 1)}>
          count is {count}
        </button>
        <p>
          Edit <code>src/App.tsx</code> and save to test HMR
        </p>
      </div>
      <p className="read-the-docs">
        Click on the Vite and React logos to learn more
      </p>
    </>
  )
}

export default App
