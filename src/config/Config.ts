// Config keys as const object (erasable syntax)
export const ConfigKey = {
  APP_NAME: 'appName',
  VERSION: 'version',
  ENVIRONMENT: 'environment',
  ENV_NAME: 'envName',
  API_URL: 'apiUrl',
  FEATURE_FLAGS: 'featureFlags',
  MAX_RETRIES: 'maxRetries',
  ENABLE_LOGGING: 'enableLogging',
  ALLOWED_ORIGINS: 'allowedOrigins',
} as const;

// Type for config key values
export type ConfigKey = typeof ConfigKey[keyof typeof ConfigKey];

// Type for config record - config keys to string values (all optional)
export type ConfigRecord = Partial<Record<ConfigKey, string>>;

/**
 * Configuration class that loads config.json and provides processed getters
 * for values that may need parsing (booleans, numbers, comma-delimited arrays)
 */
export class Config {
  private static instance: Config | null = null;
  private config: ConfigRecord | null = null;
  private loading: Promise<void> | null = null;

  private constructor() {}

  static getInstance(): Config {
    if (!Config.instance) {
      Config.instance = new Config();
    }
    return Config.instance;
  }

  /**
   * Loads the configuration file
   * Checks if we're on localhost and loads config.local.json if available,
   * otherwise loads config.json
   */
  async load(): Promise<void> {
    if (this.loading) {
      return this.loading;
    }

    this.loading = (async () => {
      const isLocalhost = window.location.hostname === 'localhost' || 
                         window.location.hostname === '127.0.0.1' ||
                         window.location.hostname === '';
      
      const configFile = isLocalhost ? 'config.local.json' : 'config.json';
      const configPath = `${import.meta.env.BASE_URL}${configFile}`;

      try {
        const response = await fetch(configPath);
        if (!response.ok) {
          // If local config doesn't exist, fall back to regular config
          if (isLocalhost && configFile === 'config.local.json') {
            const fallbackResponse = await fetch(`${import.meta.env.BASE_URL}config.json`);
            if (fallbackResponse.ok) {
              this.config = await fallbackResponse.json() as ConfigRecord;
              return;
            }
          }
          throw new Error(`Failed to load config: ${response.statusText}`);
        }
        this.config = await response.json() as ConfigRecord;
      } catch (error) {
        console.error(`Failed to load ${configFile}:`, error);
        throw error;
      }
    })();

    return this.loading;
  }

  /**
   * Get raw string value for a config key
   */
  getRaw(key: ConfigKey): string {
    if (!this.config) {
      throw new Error('Config not loaded. Call load() first.');
    }
    return this.config[key] || '';
  }

  /**
   * Get string value for a config key
   */
  getString(key: ConfigKey): string {
    return this.getRaw(key);
  }

  /**
   * Get boolean value for a config key
   * Tries to parse string values like "true", "false", "1", "0", "yes", "no"
   */
  getBoolean(key: ConfigKey): boolean {
    const value = this.getRaw(key).toLowerCase().trim();
    if (value === 'true' || value === '1' || value === 'yes' || value === 'on') {
      return true;
    }
    if (value === 'false' || value === '0' || value === 'no' || value === 'off') {
      return false;
    }
    return Boolean(value);
  }

  /**
   * Get number value for a config key
   * Tries to parse the string as a number, returns NaN if parsing fails
   */
  getNumber(key: ConfigKey): number {
    const value = this.getRaw(key);
    const parsed = Number(value);
    return isNaN(parsed) ? NaN : parsed;
  }

  /**
   * Get array value for a config key
   * Splits comma-delimited strings into an array and trims each value
   */
  getArray(key: ConfigKey): string[] {
    const value = this.getRaw(key);
    if (!value) {
      return [];
    }
    return value.split(',').map(item => item.trim()).filter(item => item.length > 0);
  }

  /**
   * Check if config is loaded
   */
  isLoaded(): boolean {
    return this.config !== null;
  }
}

