import { Client, Databases, Storage, Account, Query, ID, AuthenticationFactor } from "appwrite";

const client = new Client()
  .setEndpoint("https://fra.cloud.appwrite.io/v1")
  .setProject("6a10b73800084ed8f05c");

export const account = new Account(client);
export const database = new Databases(client);
export const storage = new Storage(client);

export const DATABASE_ID = "6a10b877003922e35b74";
export const PATCHES_COL = "6a10b92e001bb4eb6d22";
export const THUMB_BUCKET = "6a10ba5300120595bf71";

export { Query, ID };
export { AuthenticationFactor };
